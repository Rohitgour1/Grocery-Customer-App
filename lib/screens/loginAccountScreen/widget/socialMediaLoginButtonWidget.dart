import 'package:project/helper/utils/generalImports.dart';

/// Premium social-login button (Google / Apple / Email / Facebook ...).
/// Soft rounded container, very light gray fill, subtle 1px border,
/// centered icon + text, ripple on tap, no heavy shadow. Theme-aware.
class SocialMediaLoginButtonWidget extends StatelessWidget {
  final String text;
  final String logo;
  final VoidCallback onPressed;
  final Color? logoColor;

  const SocialMediaLoginButtonWidget({
    super.key,
    required this.text,
    required this.logo,
    required this.onPressed,
    this.logoColor,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    // very light gray on light theme, soft elevated surface on dark theme
    final Color fillColor = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : context.colors.primitives.neutral100;
    final Color borderColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : Colors.black.withValues(alpha: 0.06);

    return Material(
      color: fillColor,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: 1),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisAlignment: .center,
            mainAxisSize: .min,
            children: [
              defaultImg(
                image: logo,
                height: 22,
                width: 22,
                iconColor: logoColor,
                boxFit: BoxFit.fitWidth,
              ),
              getSizedBox(width: 12),
              Flexible(
                child: CustomTextLabel(
                  jsonKey: text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleMedium.copyWith(
                    color: context.colors.foregroundPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
