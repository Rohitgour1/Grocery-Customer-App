import 'package:project/helper/utils/generalImports.dart';

/// Onboarding screen (Figma node 2538:3793).
///
/// Single screen with fixed UI (title, subtitle, page indicator, CTA button)
/// and a [PageView] that slides ONLY the hero image between pages. The header
/// and button never move, so the layout stays stable while swiping. Manual
/// swipe only (no auto-advance). A soft bottom fade blends the image into the
/// CTA area.
class IntroSliderScreen extends StatefulWidget {
  const IntroSliderScreen({Key? key}) : super(key: key);

  @override
  IntroSliderScreenState createState() => IntroSliderScreenState();
}

class IntroSliderScreenState extends State<IntroSliderScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  // Hero image per slide. Figma reuses the same delivery hero on all three
  // slides; swap in distinct assets here when available.
  static const List<String> _images = [
    AppAssets.introSlide1,
    AppAssets.introSlide2,
    AppAssets.introSlide3,
  ];

  // Title and subtitle are each capped at these line counts and the header
  // reserves the full capped height, so a 1-line page and a 2-line page take up
  // exactly the same space. Without the reservation the header shrinks on short
  // copy and the indicator, hero and button all jump while swiping.
  static const int _titleMaxLines = 2;
  static const int _subtitleMaxLines = 2;

  // One line box of each style: fontSize x its height multiplier.
  static const double _titleLineHeight = 40; // 32 * (40 / 32)
  static const double _subtitleLineHeight = 24; // bodyLarge 16 * (24 / 16)

  // Title + subtitle per slide. These stay in a fixed position; only the text
  // swaps when the page changes (the widgets never slide horizontally).
  static const List<String> _titles = [
    introTitle1Label,
    introTitle2Label,
    introTitle3Label,
  ];
  static const List<String> _subtitles = [
    introDescription1Label,
    introDescription2Label,
    introDescription3Label,
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Scale the reserved heights with the device font setting, otherwise a
    // large-text user gets the last line clipped by the fixed box.
    final TextScaler textScaler = MediaQuery.textScalerOf(context);
    final double titleBoxHeight =
        textScaler.scale(_titleLineHeight) * _titleMaxLines;
    final double subtitleBoxHeight =
        textScaler.scale(_subtitleLineHeight) * _subtitleMaxLines;

    return Scaffold(
      backgroundColor: context.colors.surfaceDefault,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── fixed header: title + subtitle + indicator ──────────────
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Both text blocks sit in fixed-height boxes so the header is
                  // the same height on every slide. The title is anchored to
                  // the bottom of its box and the subtitle to the top of its
                  // own, so a short title grows upward into the spare room and
                  // the gap between the two never changes.
                  SizedBox(height: 24),
                  SizedBox(
                    height: titleBoxHeight,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: CustomTextLabel(
                        key: ValueKey('intro-title-$_currentPage'),
                        jsonKey: _titles[_currentPage],
                        softWrap: true,
                        maxLines: _titleMaxLines,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: AppTypography.font(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          height: 40 / 32,
                          // Theme-aware: dark mode ships matching *_dark
                          // illustrations on a dark surface, so text follows
                          // theme.
                          color: context.colors.foregroundPrimary,
                        ),
                      ),
                    ),
                  ),
                  getSizedBox(height: 8),
                  SizedBox(
                    height: subtitleBoxHeight,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: CustomTextLabel(
                        key: ValueKey('intro-subtitle-$_currentPage'),
                        jsonKey: _subtitles[_currentPage],
                        softWrap: true,
                        maxLines: _subtitleMaxLines,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: AppTypography.bodyLarge.copyWith(
                          color: context.colors.foregroundSecondary,
                        ),
                      ),
                    ),
                  ),
                  getSizedBox(height: 16),
                  _indicator(),
                ],
              ),
            ),
            // ── sliding hero image area + bottom fade ────────────────────
            Expanded(
              child: Stack(
                children: [
                  PageView.builder(
                    controller: _pageController,
                    itemCount: _images.length,
                    onPageChanged: (index) =>
                        setState(() => _currentPage = index),
                    itemBuilder: (context, index) {
                      // Theme picks the light/dark folder; same filename in
                      // both. Falls back to the light illustration if a dark
                      // twin is missing.
                      final String name = _images[index];
                      return Padding(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 24,
                        ),
                        child: Align(
                          child: SvgPicture.asset(
                            Constant.themedSvg(context, name),
                            fit: BoxFit.contain,
                            alignment: Alignment.topCenter,
                            // Onboarding art is built from the brand ramp, so
                            // it has to follow /api/theme like everything else.
                            colorMapper: context.colors.svgMapper,
                            errorBuilder: (_, __, ___) => SvgPicture.asset(
                              Constant.themedSvgFallback(name),
                              fit: BoxFit.contain,
                              alignment: Alignment.topCenter,
                              colorMapper: context.colors.svgMapper,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            // ── fixed CTA button ─────────────────────────────────────────
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: 16,
                end: 16,
                top: 16,
                bottom: 16,
              ),
              child: _ctaButton(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _indicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_images.length, (index) {
        final bool active = index == _currentPage;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsetsDirectional.only(end: 8),
          width: active ? 24 : 6,
          height: 6,
          decoration: BoxDecoration(
            color: active
                ? context.colors.brandBackgroundDefault
                : context.colors.brandBackgroundMuted,
            borderRadius: BorderRadius.circular(100),
          ),
        );
      }),
    );
  }

  Widget _ctaButton(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Constant.session.setBoolData(SessionManager.introSlider, true, false);
        Constant.session.setBoolData(SessionManager.keySkipLogin, true, false);
        Navigator.pushReplacementNamed(context, mainHomeScreen);
      },
      child: Container(
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          // Primary action button (Figma Button/Primary): orange #ff9900 bg,
          // white foreground — same tokens in light and dark.
          color: context.colors.component.buttonPrimaryBackgroundDefault,
          borderRadius: BorderRadius.circular(16),
        ),
        child: CustomTextLabel(
          jsonKey: letsGetStartedLabel,
          style: AppTypography.titleSmall.copyWith(
            color: context.colors.component.buttonPrimaryForegroundDefault,
          ),
        ),
      ),
    );
  }
}
