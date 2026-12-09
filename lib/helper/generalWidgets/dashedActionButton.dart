import 'package:project/helper/utils/generalImports.dart';

/// A dashed-outline action, in the app's two dashed forms.
///
/// The dashes are what distinguish this from [PrimaryButton]: it marks a slot
/// that is *empty and could be filled* — a prescription image on the cart,
/// funds on the checkout wallet card, photos on a review — rather than the
/// screen's committing action.
///
/// Two constructors, because the app draws that idea at two sizes:
///
/// - the default is Figma's "Button Medium": a full-width row, label beside an
///   18pt glyph, on a subtle fill;
/// - [DashedActionButton.dropZone] is the tall tile: a 40pt glyph above the
///   label, no fill, tighter dashes, and the muted foreground that says the
///   area is waiting for content rather than offering a command.
///
/// Both were inline copies before — the cart's `_uploadButton` and the rating
/// sheet's upload tile — which is how they drifted apart on dash length, radius
/// and colour in the first place. Keeping them in one file does not merge the
/// two looks; it makes the difference between them deliberate and visible.
class DashedActionButton extends StatelessWidget {
  const DashedActionButton({
    super.key,
    this.onTap,
    this.labelKey,
    this.label,
    this.icon,
    this.enabled = true,
  }) : _isDropZone = false,
       assert(
         labelKey != null || label != null,
         "DashedActionButton needs either a translation key or literal text",
       );

  /// The tall upload tile: glyph above label, transparent, muted.
  ///
  /// [icon] is required here — the form is mostly glyph, and without one the
  /// tile is a dashed box with a line of grey text in it.
  const DashedActionButton.dropZone({
    super.key,
    this.onTap,
    required String this.icon,
    this.labelKey,
    this.label,
    this.enabled = true,
  }) : _isDropZone = true,
       assert(
         labelKey != null || label != null,
         "DashedActionButton needs either a translation key or literal text",
       );

  /// Translation key for the label. Use [label] instead when the text carries
  /// an interpolated value.
  final String? labelKey;

  /// Already-resolved label text. Takes effect only when [labelKey] is null.
  final String? label;

  /// The glyph. Optional on the row form, required on [dropZone].
  final String? icon;

  /// Null leaves the tile inert, so a tap falls through to whatever gesture
  /// detector already wraps it. The rating sheet needs that: its tap runs a
  /// storage-permission flow before opening the picker, and a callback here
  /// would be a second way into the picker that skips those checks.
  final VoidCallback? onTap;

  /// False greys the contents and swallows the tap — used while a payment is
  /// processing.
  final bool enabled;

  /// Which of the two forms to draw. Private: callers pick by constructor, so
  /// there is no way to ask for a combination neither design has.
  final bool _isDropZone;

  @override
  Widget build(BuildContext context) {
    final KigenColors colors = context.colors;

    // The drop zone is muted whatever its state — it is an invitation, not a
    // command, and the design draws it in the same tertiary as its own dashes.
    final Color foreground = _isDropZone || !enabled
        ? colors.foregroundTertiary
        : colors.foregroundPrimary;

    final double radius = _isDropZone ? 10 : 12;
    final double iconSize = _isDropZone ? 40 : 18;

    final Widget glyph = icon == null
        ? const SizedBox.shrink()
        : defaultImg(
            image: icon!,
            height: iconSize,
            width: iconSize,
            iconColor: foreground,
          );

    final Widget text = CustomTextLabel(
      jsonKey: labelKey,
      text: label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTypography.labelLarge.copyWith(color: foreground),
    );

    return GestureDetector(
      onTap: enabled ? onTap : () {},
      child: DottedBorder(
        options: RoundedRectDottedBorderOptions(
          radius: Radius.circular(radius),
          // On the row form: borderDefault, not borderSubtle. In dark mode
          // borderSubtle and the surfaceSubtle fill below are both neutral800,
          // so the dashes had zero contrast against the box they outline. The
          // drop zone has no fill, so it can use the muted token safely.
          color: _isDropZone
              ? foreground
              : (enabled ? colors.borderDefault : colors.borderSubtle),
          dashPattern: _isDropZone ? const <double>[5] : const <double>[12, 12],
          strokeWidth: _isDropZone ? 2 : 1,
          padding: EdgeInsets.zero,
        ),
        child: Container(
          width: double.maxFinite,
          height: _isDropZone ? 100 : null,
          padding: _isDropZone
              ? const EdgeInsets.all(10)
              : const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          decoration: BoxDecoration(
            color: _isDropZone ? Colors.transparent : colors.surfaceSubtle,
            borderRadius: BorderRadius.circular(radius),
          ),
          child: _isDropZone
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[glyph, text],
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 12,
                  children: <Widget>[
                    Flexible(child: text),
                    if (icon != null) glyph,
                  ],
                ),
        ),
      ),
    );
  }
}
