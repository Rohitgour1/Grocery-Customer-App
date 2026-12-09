import 'package:project/helper/utils/generalImports.dart';

/// Home redesign - "Our Top Brands" section.
///
/// Pixel-perfect implementation of the Figma node 2006:1039 (Frame 233):
/// light-green section background, bold title, 4-column grid of brand cards
/// (white rounded icon tile + centered SemiBold label) and a global
/// [ViewAllAvatarsButton] footer linking to the full brand list.
class BrandWidget extends StatelessWidget {
  const BrandWidget({super.key});

  // Max brand cards shown before the "View All" footer (2 rows x 4).
  static const int _maxVisible = 8;

  @override
  Widget build(BuildContext context) {
    return Consumer<HomeScreenProvider>(
      builder: (context, homeScreenProvider, _) {
        final List<BrandItem> brands =
            homeScreenProvider.homeScreenData.brands ?? [];
        if (brands.isEmpty) {
          return const SizedBox.shrink();
        }

        final List<BrandItem> visible = brands.take(_maxVisible).toList();
        // The "View More" avatars preview ONLY the hidden brands (the ones the
        // user reaches by tapping the button) — never the already-shown cards.
        final List<BrandItem> hidden = brands.skip(_maxVisible).toList();
        final List<String> avatarUrls = hidden
            .map((b) => b.imageUrl ?? "")
            .where((url) => url.isNotEmpty)
            .take(3)
            .toList();

        return Container(
          width: double.infinity,
          color: context.colors.brandBackgroundSubtle,
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CustomTextLabel(
                jsonKey: ourTopBrandsLabel,
                style: AppTypography.titleMedium.copyWith(
                  color: context.colors.foregroundPrimary,
                ),
              ),
              getSizedBox(height: 12),
              GridView.builder(
                itemCount: visible.length,
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 80.5 / 116.5,
                ),
                itemBuilder: (BuildContext context, int index) {
                  final BrandItem brand = visible[index];
                  return _BrandCard(
                    brand: brand,
                    onTap: () {
                      Navigator.pushNamed(
                        context,
                        productListScreen,
                        arguments: [
                          "brand",
                          brand.id.toString(),
                          brand.translations?.name ?? "",
                        ],
                      );
                    },
                  );
                },
              ),
              // Only show "View More" when there are brands beyond the grid.
              if (hidden.isNotEmpty) ...[
                getSizedBox(height: 12),
                ViewAllAvatarsButton(
                  imageUrls: avatarUrls,
                  count: hidden.length,
                  onTap: () {
                    Navigator.pushNamed(context, brandListScreen);
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _BrandCard extends StatelessWidget {
  final BrandItem brand;
  final VoidCallback onTap;

  const _BrandCard({required this.brand, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final Color tileBg = resolveIconCardBgColor(
      context,
      itemLightHex: brand.backgroundColorForLightTheme,
      itemDarkHex: brand.backgroundColorForDarkTheme,
      globalLightHex: Constant.brandBgColorLightTheme,
      globalDarkHex: Constant.brandBgColorDarkTheme,
      fallback: context.colors.brandBackgroundSubtle,
    );
    // Transparent API bg -> invisible fill, so add a subtle border to keep the
    // rounded tile reading as a card (both themes). Real color / default tint
    // keeps no border.
    final bool isTransparentBg = tileBg.a == 0;

    return Bouncing(
      onTap: onTap,
      // Square icon tile top-aligned at a fixed full-cell-width size so every
      // tile is identical and rows line up regardless of 1- vs 2-line labels.
      // The label takes the remaining cell height below (ellipsised).
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: tileBg,
                border: isTransparentBg
                    ? Border.all(
                        color: context.colors.foregroundTertiary.withValues(
                          alpha: 0.35,
                        ),
                      )
                    : null,
                borderRadius: BorderRadius.circular(12),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: setNetworkImg(
                  image: brand.imageUrl ?? "",
                  boxFit: BoxFit.contain,
                ),
              ),
            ),
          ),
          getSizedBox(height: 6),
          Expanded(
            child: CustomTextLabel(
              text: brand.translations?.name ?? "",
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySmall.copyWith(
                color: context.colors.foregroundPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
