import 'package:project/helper/utils/generalImports.dart';

/// Cart flow — "Top App Bar" (Figma nodes 256:5523 cart, 627:7913 offers).
///
/// Title on the start side with optional 48pt circular buttons either end, and
/// a hairline under the whole bar. Same structure as [ProductDetailAppBar]: the
/// fill runs behind the status bar while a [SafeArea] insets only the row, so
/// the buttons never sit under the clock.
class CartAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Translation key for the title. Defaults to the cart screen's own.
  final String titleJsonKey;

  /// The cart design has no back arrow — it is a navigation tab there. Pushed
  /// screens (and the offers list) need one, so they pass it in.
  final bool showBackButton;

  /// Search shortcut on the end side, on the cart itself only.
  final bool showSearchButton;

  const CartAppBar({
    super.key,
    this.titleJsonKey = myCartLabel,
    this.showBackButton = false,
    this.showSearchButton = true,
  });

  /// Figma height: 48pt button inside 8pt vertical padding.
  static const double height = 64;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  Widget _circleButton(
    BuildContext context, {
    required String image,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: context.colors.surfaceSubtle,
          shape: BoxShape.circle,
        ),
        child: defaultImg(
          image: image,
          height: 24,
          width: 24,
          boxFit: BoxFit.contain,
          iconColor: context.colors.foregroundPrimary,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surfaceDefault,
        border: Border(bottom: BorderSide(color: context.colors.borderSubtle)),
      ),
      child: SafeArea(
        bottom: false,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            spacing: 16,
            children: [
              if (showBackButton)
                _circleButton(
                  context,
                  image: AppAssets.icArrowBackIcon,
                  onTap: () => Navigator.pop(context),
                ),
              Expanded(
                child: CustomTextLabel(
                  jsonKey: titleJsonKey,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleMedium.copyWith(
                    color: context.colors.foregroundPrimary,
                  ),
                ),
              ),
              if (showSearchButton)
                _circleButton(
                  context,
                  image: AppAssets.searchNormalIcon,
                  onTap: () =>
                      Navigator.pushNamed(context, productSearchScreen),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
