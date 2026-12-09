import 'package:project/helper/utils/generalImports.dart';

/// Home redesign - "Shop by Category" section.
///
/// Pixel-perfect implementation of the Figma node 2001:9171:
/// white rounded-top card, bold title, 4-column grid of category cards
/// (light-green rounded icon box + centered SemiBold label).
class CategoryWidget extends StatelessWidget {
  final List<CategoryItem>? categories;
  final Color? color;

  const CategoryWidget({super.key, this.categories, this.color});

  /// Rows the home section shows before deferring the rest to "View All".
  ///
  /// Rows rather than a flat count, because the column count follows the
  /// screen ([categoryGridColumnsForWidth]) — a fixed count would leave a
  /// ragged half-row on any width it was not chosen for. Two rows is 8 tiles on
  /// a phone, 10 on a medium screen, 14 on an expanded one.
  static const int _maxRows = 2;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      // Top corner radius intentionally NOT applied here. The rounded top is
      // owned by the single content wrapper in homeScreen so the first visible
      // section inherits it regardless of dynamic section order.
      color: Theme.of(context).cardColor,
      padding: const EdgeInsets.all(16),
      // Wraps the header too, not just the grid: whether "View All" shows
      // depends on the column count, which is a function of the width.
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          // Container padding is applied above and the grid's own is zero, so
          // the incoming width is the grid's own.
          final List<CategoryItem> all = categories ?? const <CategoryItem>[];
          final int maxVisible =
              categoryGridColumnsForWidth(constraints.maxWidth) * _maxRows;
          final bool hasMore = all.length > maxVisible;
          final List<CategoryItem> visible = hasMore
              ? all.sublist(0, maxVisible)
              : all;

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context, showViewAll: hasMore),
              getSizedBox(height: 12),
              GridView.builder(
                itemCount: visible.length,
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: categoryGridDelegate(
                  constraints.maxWidth,
                  MediaQuery.textScalerOf(context),
                ),
                itemBuilder: (BuildContext context, int index) {
                  final CategoryItem category = visible[index];
                  return CategoryCard(
                    category: category,
                    onTap: () {
                      if (category.hasChild ?? false) {
                        Navigator.pushNamed(
                          context,
                          categoryListScreen,
                          arguments: [
                            ScrollController(),
                            category.translations?.name,
                            category.id.toString(),
                            category.imageUrl,
                          ],
                        );
                      } else {
                        Navigator.pushNamed(
                          context,
                          productListScreen,
                          arguments: [
                            "category",
                            category.id.toString(),
                            category.translations?.name ?? "",
                          ],
                        );
                      }
                    },
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  /// Figma 69:372 / 69:373 — section title with a plain "View All" opposite it.
  /// Deliberately not [TitleHeaderWithViewAllOption], which is the earlier
  /// "See All" + arrow header the brand, seller and country sections still use.
  Widget _buildHeader(BuildContext context, {required bool showViewAll}) {
    return Row(
      children: [
        Expanded(
          child: CustomTextLabel(
            jsonKey: shopByCategoriesLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.titleMedium.copyWith(
              color: context.colors.foregroundPrimary,
            ),
          ),
        ),
        if (showViewAll)
          GestureDetector(
            // The Categories tab, rather than a pushed route: it is already the
            // full browsable tree, and pushing over a bottom-nav tab would
            // strand the user behind a back arrow.
            onTap: () =>
                context.read<HomeMainScreenProvider>().selectBottomMenu(1),
            behavior: HitTestBehavior.opaque,
            child: CustomTextLabel(
              jsonKey: viewAllLabel,
              style: AppTypography.labelLarge.copyWith(
                color: context.colors.foregroundSecondary,
              ),
            ),
          ),
      ],
    );
  }
}

/// Grid delegate for a grid of [CategoryCard]s. [availableWidth] is the width
/// the grid itself gets, i.e. after any padding the parent applies. Shared by
/// home's "Shop by Category" and the category screen so the two cannot drift.
///
/// Cell height comes from the card rather than a fixed childAspectRatio. A
/// ratio scales the label box with the cell width, but the label is sized by
/// the type scale and the user's text scale, neither of which follows the
/// width -- so on a narrow phone the ratio starved it and the second line
/// clipped.
SliverGridDelegate categoryGridDelegate(
  double availableWidth,
  TextScaler textScaler,
) {
  const double spacing = 12;
  final int columns = categoryGridColumnsForWidth(availableWidth);
  final double cellWidth = (availableWidth - (columns - 1) * spacing) / columns;
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: columns,
    crossAxisSpacing: spacing,
    mainAxisSpacing: spacing,
    mainAxisExtent: CategoryCard.heightForWidth(cellWidth, textScaler),
  );
}

/// Home redesign "Shop by Category" card: rounded primary@10% icon tile +
/// contained image + 2-line centered label. Reused on the category screen so
/// both places share the exact same card. Cell height is owned by the grid,
/// which must size it with [heightForWidth].
class CategoryCard extends StatelessWidget {
  final CategoryItem category;
  final VoidCallback onTap;

  /// Gap between the icon tile and the label (Figma 2078:7206).
  static const double _labelGap = 6;

  /// Tile corner radius (Figma 69:375). Named because the tile background and
  /// the artwork clipped inside it have to round by the same amount or the
  /// corners read as a double edge.
  static const double _tileRadius = 12;

  /// Label lines before it ellipsises.
  static const int _labelMaxLines = 2;

  /// Height the card needs at [cellWidth]: square icon tile + gap + label.
  /// The label term does not follow the width -- it is the type scale's line
  /// box, grown by the user's [textScaler].
  static double heightForWidth(double cellWidth, TextScaler textScaler) =>
      cellWidth +
      _labelGap +
      _labelMaxLines *
          (textScaler.scale(AppTypography.labelMedium.fontSize!) *
              AppTypography.labelMedium.height!);

  /// Marks the card as the current choice — the rail on the subcategory screen
  /// (Figma 2078:7367). Selection lands on the tile, not the label: the label is
  /// already `foreground/primary` in both states.
  final bool selected;

  const CategoryCard({
    super.key,
    required this.category,
    required this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final Color tileBg = resolveIconCardBgColor(
      context,
      itemLightHex: category.backgroundColorForLightTheme,
      itemDarkHex: category.backgroundColorForDarkTheme,
      globalLightHex: Constant.categoryBgColorLightTheme,
      globalDarkHex: Constant.categoryBgColorDarkTheme,
      // Surface/Subtle when the admin sets no colour, per Figma 2078:7206. On
      // the Categories tab that equals the page behind it, so the tile reads as
      // artwork on the page; inside home's white section it reads as a tile.
      // Either way it is a token, so it follows the theme.
      fallback: context.colors.surfaceSubtle,
    );

    return Bouncing(
      onTap: onTap,
      // Compact card (Blinkit/Zepto style): soft-gray square icon tile pinned to
      // the top so every tile is identical and rows line up; the image fills
      // ~75% of the square (centered); the label sits just below it (2 lines,
      // ellipsised). Cell height is fixed by the grid so all cards match.
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 1,
            // 4 on the sides only, per Figma 2078:7206 — the artwork is the
            // point of the tile, so it fills the square rather than sitting in
            // it. `contain` keeps a non-square image from cropping.
            child: Container(
              decoration: BoxDecoration(
                // Selection overrides the admin's own tile colour: it has to be
                // legible as a state, and an arbitrary per-category tint cannot
                // carry that.
                color: selected ? context.colors.brandBackgroundSubtle : tileBg,
                borderRadius: BorderRadius.circular(_tileRadius),
                border: selected
                    ? Border.all(color: context.colors.brandBorderDefault)
                    : null,
              ),
              // Clipped to the tile's own radius, like the brand, seller and
              // country cards already are.
              //
              // The rounding is otherwise invisible in production: the admin
              // sends `#00000000` for the tile colour, which `parseHexColor`
              // honours as a real transparent choice, so the `borderRadius`
              // above paints nothing. What is left on screen is the artwork,
              // and category artwork is an opaque square — 500x500 RGB with no
              // alpha channel, cream background baked in — so its corners are
              // the corners the user sees. Clipping is what puts the radius
              // back on the thing that is actually drawn.
              child: Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(_tileRadius),
                  child: setNetworkImg(
                    image: category.imageUrl ?? "",
                    boxFit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
          getSizedBox(height: _labelGap),
          Expanded(
            child: CustomTextLabel(
              text: category.translations?.name ?? "",
              textAlign: TextAlign.center,
              maxLines: _labelMaxLines,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelMedium.copyWith(
                color: context.colors.foregroundPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
