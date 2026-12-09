import 'package:project/helper/utils/generalImports.dart';

class SectionWidget extends StatelessWidget {
  final String position;

  SectionWidget({super.key, required this.position});

  @override
  Widget build(BuildContext context) {
    return Consumer<HomeScreenProvider>(
      builder: (context, homeScreenProvider, _) {
        if (homeScreenProvider.homeScreenData.sections != null &&
            homeScreenProvider.homeScreenData.sections!.isNotEmpty) {
          return Column(
            children: List.generate(
              homeScreenProvider.homeScreenData.sections?.length ?? 0,
              (index) {
                Sections? section =
                    homeScreenProvider.homeScreenData.sections?[index];
                if (position.toString() == section!.position.toString()) {
                  bool hasProducts =
                      section.products != null && section.products!.isNotEmpty;
                  bool hasBelowOfferImages = context
                      .read<HomeScreenProvider>()
                      .homeOfferImagesMap
                      .containsKey("below_section-${section.id ?? ""}");

                  if (!hasProducts && !hasBelowOfferImages) {
                    return SizedBox.shrink();
                  }

                  // Shop bundles only a teaser subset of the section's products
                  // (the full set — often hundreds — lives behind "View More").
                  // So show ALL bundled products in the list and preview a few
                  // of the later bundled images in the button.
                  // `coverImage`, not `imageUrl`: multi-variant products carry
                  // no product-level image, so filtering on the raw field left
                  // this empty and the button drew no avatars at all.
                  final List<String> previewImageUrls = section
                      .products!
                      .reversed
                      .map((p) => p.coverImage)
                      .where((url) => url.isNotEmpty)
                      .take(3)
                      .toList();

                  return Container(
                    decoration: BoxDecoration(
                      color:
                          (section.backgroundColorForDarkTheme.toString() ==
                                  "null" ||
                              section.backgroundColorForDarkTheme
                                  .toString()
                                  .isEmpty ||
                              section.backgroundColorForLightTheme.toString() ==
                                  "null" ||
                              section.backgroundColorForLightTheme
                                  .toString()
                                  .isEmpty)
                          ? Theme.of(context).cardColor
                          : Color(
                              getColorFromHex(
                                section.backgroundColorForDarkTheme.toString(),
                                section.backgroundColorForLightTheme.toString(),
                                context,
                              ),
                            ),
                    ),
                    padding: EdgeInsetsDirectional.only(top: 10),
                    margin: EdgeInsetsDirectional.only(top: 10),
                    child: Column(
                      mainAxisSize: .min,
                      children: [
                        if (hasProducts) ...[
                          TitleHeaderWithViewAllOption(
                            title: section.translations?.title ?? "",
                            subtitle:
                                section.translations?.shortDescription ?? "",
                            showSeeAll: false,
                            onTap: () {
                              Navigator.pushNamed(
                                context,
                                productListScreen,
                                arguments: [
                                  "sections",
                                  section.id.toString(),
                                  section.translations?.title ?? "",
                                ],
                              );
                            },
                          ),
                          if (section.styleApp.toString() == "style_1")
                            SectionProductListStyle1(
                              products: section.products!,
                              heroTagPrefix: 'section-${section.id}',
                            ),
                          if (section.styleApp.toString() == "style_2")
                            SectionProductListStyle2(
                              products: section.products!,
                              heroTagPrefix: 'section-${section.id}',
                            ),
                          if (section.styleApp.toString() == "style_3")
                            SectionProductListStyle3(
                              products: section.products!,
                              heroTagPrefix: 'section-${section.id}',
                            ),
                          if (section.styleApp.toString() == "style_4")
                            SectionProductListStyle4(
                              image: section.bannerApp.toString(),
                              products: section.products!,
                              heroTagPrefix: 'section-${section.id}',
                            ),
                          // "View More" → full product list for this section
                          // (the bundled list is only a teaser subset).
                          //
                          // Not drawn for a section carrying one or two
                          // products: the row is already the whole section, so
                          // the button opened a list with nothing in it the
                          // user had not just scrolled past.
                          if (section.products!.length >=
                              minItemsToOfferViewAll)
                            Padding(
                              padding: const EdgeInsetsDirectional.fromSTEB(
                                16,
                                12,
                                16,
                                4,
                              ),
                              child: ViewAllAvatarsButton(
                                imageUrls: previewImageUrls,
                                count: section.products!.length,
                                onTap: () {
                                  Navigator.pushNamed(
                                    context,
                                    productListScreen,
                                    arguments: [
                                      "sections",
                                      section.id.toString(),
                                      section.translations?.title ?? "",
                                    ],
                                  );
                                },
                              ),
                            ),
                        ],
                        //below section offer images
                        if (hasBelowOfferImages)
                          OfferImagesWidget(
                            offerImages: context
                                .read<HomeScreenProvider>()
                                .homeOfferImagesMap["below_section-${section.id ?? ""}"]
                                ?.toList(),
                          ),
                      ],
                    ),
                  );
                } else {
                  return SizedBox.shrink();
                }
              },
            ),
          );
        } else {
          return SizedBox.shrink();
        }
      },
    );
  }
}
