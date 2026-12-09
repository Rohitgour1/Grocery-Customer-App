import 'package:project/helper/utils/generalImports.dart';

enum VoiceSearchState { initial, listening, listened, output_empty, error }

class VoiceSearchProvider extends ChangeNotifier {
  VoiceSearchState voiceSearchState = VoiceSearchState.initial;
  String lastWords = '';
  bool hasSpeech = false;

  changeState({
    required VoiceSearchState state,
    String? result,
    bool? hasSpeech,
  }) {
    voiceSearchState = state;
    // Omitted means "leave it alone", not "reset it". These used to fall back
    // to ""/false, so any status or error callback silently erased the words
    // already recognised — and `hasSpeech` was false again one frame after
    // initialize() set it.
    if (result != null) lastWords = result;
    if (hasSpeech != null) this.hasSpeech = hasSpeech;
    notifyListeners();
  }
}
