import 'package:project/helper/utils/generalImports.dart';

/// Figma node 181:3004 — "Prescription required" badge.
///
/// Two states from the same component:
///
/// * collapsed (`Expanded=False`, 26x26) — the Rx glyph alone, used wherever a
///   product image is small enough that a label would cover it: list cards,
///   cart thumbnails.
/// * expanded (`Expanded=True`) — glyph plus label, used on product detail.
///
/// Pass [animateOnce] to play Figma's 300ms reveal: the badge starts collapsed,
/// expands, holds, then settles back. The motion spec (nodes 181:3006/181:3008)
/// fades the label 0 -> 100 and nudges the glyph 4px along the main axis, both
/// on cubic(0, 0, 0.58, 1) — which is exactly [Curves.easeOut].
///
/// Shows nothing unless the module is pharmacy and the product actually needs a
/// prescription, so call sites can hand it any product without pre-checking.
class PrescriptionBadge extends StatefulWidget {
  /// The product's `require_prescription`, "1" when one is needed.
  final String requirePrescription;

  /// Plays the collapsed -> expanded -> collapsed reveal once on first build.
  /// Without it the badge renders collapsed and static.
  final bool animateOnce;

  const PrescriptionBadge({
    super.key,
    required this.requirePrescription,
    this.animateOnce = false,
  });

  /// True when this build of the app should draw the badge at all.
  static bool isRequired(String requirePrescription) =>
      requirePrescription == "1" &&
      Constant.session.getModuleId() == Constant.pharmacyModuleId;

  @override
  State<PrescriptionBadge> createState() => _PrescriptionBadgeState();
}

class _PrescriptionBadgeState extends State<PrescriptionBadge>
    with SingleTickerProviderStateMixin {
  /// Figma's timeline is 300ms in each direction; the hold between them is a
  /// product decision rather than a design token — long enough to read three
  /// words, short enough not to sit over the image.
  static const Duration _revealDuration = Duration(milliseconds: 300);
  static const Duration _holdDuration = Duration(milliseconds: 1800);

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _revealDuration,
      reverseDuration: _revealDuration,
    );
    if (widget.animateOnce) _playOnce();
  }

  Future<void> _playOnce() async {
    // Every await can outlive the widget, so each one is re-checked. A detail
    // screen popped mid-reveal would otherwise drive a disposed controller.
    if (!mounted) return;
    await _controller.forward();
    if (!mounted) return;
    await Future<void>.delayed(_holdDuration);
    if (!mounted) return;
    await _controller.reverse();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!PrescriptionBadge.isRequired(widget.requirePrescription)) {
      return const SizedBox.shrink();
    }

    final Animation<double> reveal = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeOut.flipped,
    );

    return AnimatedBuilder(
      animation: reveal,
      builder: (context, _) {
        final double t = reveal.value;
        return Container(
          height: 26,
          padding: EdgeInsetsDirectional.only(
            // Collapsed centres the glyph on 4pt; expanded opens to 8pt at the
            // start and 12pt after the label.
            start: 4 + 4 * t,
            end: 4 + 8 * t,
          ),
          decoration: BoxDecoration(
            color: context.colors.backgroundInverse,
            borderRadius: BorderRadius.circular(100),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              defaultImg(
                image: AppAssets.prescriptionRxIcon,
                height: 18,
                width: 18,
                iconColor: context.colors.foregroundInverse,
              ),
              // Width is driven rather than the whole row being laid out and
              // clipped, so the pill itself grows — a ClipRect would keep the
              // badge at full width and only hide the text.
              ClipRect(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: t,
                  child: Opacity(
                    opacity: t,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(start: 6),
                      child: CustomTextLabel(
                        jsonKey: prescriptionRequiredTitleLabel,
                        maxLines: 1,
                        softWrap: false,
                        style: AppTypography.labelMedium.copyWith(
                          color: context.colors.foregroundInverse,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
