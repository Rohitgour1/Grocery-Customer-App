import 'package:project/helper/utils/generalImports.dart';

/// Figma "Button_Large" / "Button Medium" / "Button Small" — the brand-filled
/// action button.
///
/// Colours come from the Kigen *component* layer (Button/Primary/*), not the
/// semantic one: `foregroundOnBrand` is a near-black, so a label built from it
/// reads dark on the orange fill.
///
/// Use [PrimaryButton.small] for Figma's Button Small (1221:7491) rather than
/// shrinking the default with a [SizedBox] — the small size is a different
/// label style and a different padding, not just a shorter box.
class PrimaryButton extends StatelessWidget {
  /// Translation key for the label. Ignored when [text] is given.
  final String? jsonKey;

  /// Literal label, for text that already carries interpolated values.
  final String? text;

  final VoidCallback onTap;

  /// Disabled buttons keep their footprint but drop to the component's
  /// disabled pair and stop responding.
  final bool enabled;

  /// 52 for Button_Large (the design's default), 42 for Button Medium.
  final double height;

  final double borderRadius;

  /// Optional 24pt trailing glyph, e.g. the arrow on "Let's Get Spin!".
  final String? trailingIcon;

  /// Swaps the label for a spinner and stops responding, without changing the
  /// button's size — the surrounding layout must not reflow while an action is
  /// in flight.
  final bool isLoading;

  /// Label style. Null falls back to `labelMedium` when [dense], `labelLarge`
  /// otherwise. Resolved in `build` because both come from a non-const getter.
  final TextStyle? textStyle;

  /// Small size: a `labelMedium` label instead of `labelLarge`.
  final bool dense;

  /// Inset either side of the label.
  final double horizontalPadding;

  /// Whether the button fills the width it is given. False makes it hug its
  /// label, so the caller does not have to guess a width that fits every
  /// translation.
  final bool expand;

  const PrimaryButton({
    super.key,
    this.jsonKey,
    this.text,
    required this.onTap,
    this.enabled = true,
    this.height = 52,
    this.borderRadius = 16,
    this.trailingIcon,
    this.isLoading = false,
    this.textStyle,
    this.horizontalPadding = 12,
    this.expand = true,
    this.dense = false,
  }) : assert(
         jsonKey != null || text != null,
         'PrimaryButton needs either a jsonKey or a text',
       );

  /// Figma "Button Small" (1221:7491) — 31 tall, 20 either side of a
  /// `labelMedium` label, radius 8, hugging its text rather than filling.
  ///
  /// Hugging is deliberate: the design measures 72 wide for "Apply", but that is
  /// the width of *English*. A fixed 72 would clip a longer translation, and a
  /// fixed 84 (what the offer strip used to pin) is 12pt wider than the design
  /// on every locale that fits.
  const PrimaryButton.small({
    super.key,
    this.jsonKey,
    this.text,
    required this.onTap,
    this.enabled = true,
    this.trailingIcon,
    this.isLoading = false,
  }) : height = 31,
       borderRadius = 8,
       textStyle = null,
       horizontalPadding = 20,
       expand = false,
       dense = true,
       assert(
         jsonKey != null || text != null,
         'PrimaryButton needs either a jsonKey or a text',
       );

  @override
  Widget build(BuildContext context) {
    final KigenComponentColors component = context.colors.component;
    final Color background = enabled
        ? component.buttonPrimaryBackgroundDefault
        : component.buttonPrimaryBackgroundDisabled;
    final Color foreground = enabled
        ? component.buttonPrimaryForegroundDefault
        : component.buttonPrimaryForegroundDisabled;

    return GestureDetector(
      onTap: enabled && !isLoading ? onTap : null,
      child: Container(
        height: height,
        width: expand ? double.maxFinite : null,
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        child: isLoading
            ? SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: foreground,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 12,
                children: [
                  Flexible(
                    child: CustomTextLabel(
                      text: text,
                      jsonKey: text == null ? jsonKey : null,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          (textStyle ??
                                  (dense
                                      ? AppTypography.labelMedium
                                      : AppTypography.labelLarge))
                              .copyWith(color: foreground),
                    ),
                  ),
                  if (trailingIcon != null)
                    defaultImg(
                      image: trailingIcon!,
                      height: 24,
                      width: 24,
                      iconColor: foreground,
                    ),
                ],
              ),
      ),
    );
  }
}
