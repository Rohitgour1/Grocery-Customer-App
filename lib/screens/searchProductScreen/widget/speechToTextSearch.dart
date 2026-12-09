import 'package:project/helper/utils/generalImports.dart';
import 'package:speech_to_text/speech_recognition_result.dart';

class SpeechToTextSearch extends StatefulWidget {
  const SpeechToTextSearch({Key? key}) : super(key: key);

  @override
  _SpeechToTextSearchState createState() => _SpeechToTextSearchState();
}

class _SpeechToTextSearchState extends State<SpeechToTextSearch> {
  final SpeechToText speech = SpeechToText();

  /// Captured once, never read off `context` inside a platform callback: those
  /// arrive after the sheet is gone, and `context.read` on a defunct element
  /// throws.
  late final VoiceSearchProvider _voice;

  /// Set in [dispose]. The speech engine keeps delivering status and error
  /// callbacks after `cancel()`, and every one of them must become a no-op.
  bool _closed = false;

  /// True once a result is on its way back to the search screen.
  bool _finishing = false;

  String _currentLocaleId = '';
  double minSoundLevel = 50000;
  double maxSoundLevel = -50000;
  double level = 0.0;

  @override
  void initState() {
    super.initState();
    _voice = context.read<VoiceSearchProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      initSpeechState();
    });
  }

  @override
  void dispose() {
    _closed = true;
    speech.cancel();
    super.dispose();
  }

  void errorListener(SpeechRecognitionError error) {
    if (_closed) return;
    debugPrint(
      'Voice search error: ${error.errorMsg} (permanent: ${error.permanent})',
    );

    // A non-permanent error is usually `error_no_match` or
    // `error_speech_timeout` — the engine giving up on silence. If words were
    // already recognised, that is the end of the utterance, not a failure, so
    // run them rather than making the user say it again.
    final String words = _voice.lastWords.trim();
    if (!error.permanent && words.isNotEmpty) {
      _finish(words);
      return;
    }
    _voice.changeState(state: VoiceSearchState.error);
  }

  void statusListener(String status) {
    if (_closed) return;

    if (status == 'listening') {
      _voice.changeState(state: VoiceSearchState.listening);
      return;
    }

    // 'notListening' and 'done' both mean the turn ended normally — only
    // 'notListening' used to fall through to the error branch.
    _voice.changeState(state: VoiceSearchState.listened);

    // Belt and braces alongside the finalTimeout above: if the session closed
    // and words were recognised, that is the result, whether or not the engine
    // ever labelled one final.
    final String words = _voice.lastWords.trim();
    if (words.isNotEmpty) _finish(words);
  }

  Future<void> initSpeechState() async {
    final isInitialized = await speech.initialize(
      onError: errorListener,
      onStatus: statusListener,
      debugLogging: false,
      // MUST stay above the plugin's 50ms `_minFinalTimeout`. At or below it,
      // `_stop()` skips arming `_notifyFinalTimer` entirely, so when Android
      // ends a session with only partial results — which is the normal case —
      // nothing ever promotes the last partial to a final one and
      // `result.finalResult` never becomes true. This was 0, and that is why
      // the sheet sat there showing the recognised words and doing nothing.
      finalTimeout: const Duration(seconds: 1),
    );
    if (!mounted || _closed) return;
    if (!isInitialized) {
      // No recogniser on the device, or the permission was revoked between the
      // grant and here. Say so instead of sitting on "Listening…" forever.
      _voice.changeState(state: VoiceSearchState.error);
      return;
    }
    _voice.changeState(state: VoiceSearchState.listening, hasSpeech: true);
    _currentLocaleId = await _resolveLocaleId();
    if (!mounted || _closed) return;
    startListening();
  }

  /// Pick a locale the recogniser actually offers.
  ///
  /// The app's language code is a bare `en`/`hi`; `listen` wants a full id such
  /// as `en_US`. Handing it the short code — or the hardcoded `"EN"` this used
  /// to fall back to — makes the engine fail the whole session, which surfaced
  /// as an error callback and no result. Match on the language prefix, then the
  /// device's own locale, then let the plugin default.
  Future<String> _resolveLocaleId() async {
    final String code = Constant.session
        .getData(SessionManager.keySelectedLanguageCode)
        .trim()
        .toLowerCase();

    try {
      if (code.isNotEmpty) {
        final List<LocaleName> available = await speech.locales();
        for (final LocaleName locale in available) {
          final String id = locale.localeId.toLowerCase();
          if (id == code ||
              id.startsWith('${code}_') ||
              id.startsWith('$code-')) {
            return locale.localeId;
          }
        }
      }
      final LocaleName? system = await speech.systemLocale();
      return system?.localeId ?? '';
    } catch (e) {
      debugPrint('Voice search locale lookup failed: $e');
      return '';
    }
  }

  void startListening() {
    if (_closed) return;
    _finishing = false;
    _voice.changeState(state: VoiceSearchState.listening, result: "");
    speech.listen(
      onResult: resultListener,
      listenFor: const Duration(seconds: 30),
      // The 3s of silence that ends an utterance and submits the search.
      pauseFor: const Duration(seconds: 3),
      localeId: _currentLocaleId.isEmpty ? null : _currentLocaleId,
      onSoundLevelChange: soundLevelListener,
    );
  }

  void soundLevelListener(double level) {
    minSoundLevel = min(minSoundLevel, level);
    maxSoundLevel = max(maxSoundLevel, level);
  }

  void resultListener(SpeechRecognitionResult result) {
    if (_closed) return;
    _voice.changeState(
      state: VoiceSearchState.listening,
      result: result.recognizedWords,
    );
    if (result.finalResult) _finish(result.recognizedWords);
  }

  /// Hand [words] back to the search screen, which fills the field and submits.
  /// The beat before closing is so the recognised text is legible for a moment
  /// rather than the sheet vanishing mid-sentence.
  void _finish(String words) {
    // Reachable from the final result, the final-result timeout and the end of
    // session. Whichever gets here first wins; the rest are ignored.
    if (_finishing) return;
    final String query = words.trim();
    if (query.isEmpty) {
      if (!_closed) _voice.changeState(state: VoiceSearchState.error);
      return;
    }
    _finishing = true;
    Future.delayed(const Duration(seconds: 1)).then((_) {
      if (_closed || !mounted) return;
      Navigator.of(context, rootNavigator: true).pop(query);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: context.height / 3.0,
      width: MediaQuery.sizeOf(context).width,
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadiusDirectional.only(
          topStart: Radius.circular(10),
          topEnd: Radius.circular(10),
        ),
      ),
      child: Consumer<VoiceSearchProvider>(
        builder: (context, voiceSearchProvider, child) {
          return Column(
            mainAxisAlignment: .center,
            crossAxisAlignment: .center,
            mainAxisSize: .min,
            children: [
              getSizedBox(height: 20),
              if (voiceSearchProvider.voiceSearchState ==
                  VoiceSearchState.listening)
                CustomTextLabel(
                  jsonKey: listeningLabel,
                  style: AppTypography.titleMedium.copyWith(
                    color: context.colors.foregroundPrimary,
                  ),
                ),
              if (voiceSearchProvider.voiceSearchState ==
                  VoiceSearchState.error)
                CustomTextLabel(
                  jsonKey: sorryDidntHearTryAgainLabel,
                  style: AppTypography.titleMedium.copyWith(
                    color: context.colors.foregroundPrimary,
                  ),
                ),
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 35),
                child: GestureDetector(
                  onTap: () {
                    if (voiceSearchProvider.hasSpeech ||
                        speech.isNotListening) {
                      startListening();
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: context.colors.brandBackgroundDefault,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: defaultImg(
                      image: AppAssets.voiceSearchIcon,
                      iconColor: Colors.white,
                    ),
                  ),
                ),
              ),
              if (voiceSearchProvider.lastWords.isNotEmpty)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    top: 20,
                    bottom: 20,
                  ),
                  child: Text(
                    voiceSearchProvider.lastWords,
                    style: AppTypography.bodyMedium.copyWith(
                      color: Theme.of(context).colorScheme.onPrimary,
                    ),
                  ),
                ),
              if (voiceSearchProvider.voiceSearchState ==
                  VoiceSearchState.error)
                Container(
                  padding: const EdgeInsetsDirectional.only(top: 35),
                  child: Center(
                    child: CustomTextLabel(
                      jsonKey: tapMicrophoneToTryAgainLabel,
                      style: AppTypography.titleMedium.copyWith(
                        color: context.colors.foregroundPrimary,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
