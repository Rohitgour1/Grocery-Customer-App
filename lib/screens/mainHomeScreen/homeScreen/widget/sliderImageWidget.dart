import 'package:project/helper/utils/generalImports.dart';

class SliderImageWidget extends StatefulWidget {
  final List<Sliders> sliders;

  const SliderImageWidget({Key? key, required this.sliders}) : super(key: key);

  @override
  State<SliderImageWidget> createState() => _SliderImageWidgetState();
}

class _SliderImageWidgetState extends State<SliderImageWidget> {
  PageController _pageController = PageController(initialPage: 0);
  Timer? _autoScrollTimer;

  /// Figma 721:8734 — the banner is 340 x 126 sitting inside a 16pt margin,
  /// with a 12pt radius.
  static const double _margin = 16;
  static const double _aspect = 340 / 126;
  static final BorderRadius _radius = BorderRadius.circular(12);

  @override
  void initState() {
    super.initState();
    _autoScrollTimer = Timer.periodic(Duration(seconds: 3), (timer) {
      if (!mounted || !_pageController.hasClients) return;
      final provider = context.read<SliderImagesProvider>();
      final nextIndex =
          provider.currentSliderImageIndex < (widget.sliders.length - 1)
          ? provider.currentSliderImageIndex + 1
          : 0;
      provider.setSliderCurrentIndexImage(nextIndex);
      _pageController.animateToPage(
        nextIndex,
        duration: Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.sliders.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        // Height follows the width at the design's 340:126 rather than being
        // pinned: a fixed 190 came out 2.0:1 on a phone against the design's
        // 2.7:1, and the surplus showed as dead space above and below the
        // artwork. Derived, so it holds at every width instead of one.
        final double imageWidth = constraints.maxWidth - _margin * 2;
        final double imageHeight = imageWidth / _aspect;

        return Column(
          children: [
            SizedBox(
              height: imageHeight + _margin * 2,
              child: PageView.builder(
                controller: _pageController,
                scrollDirection: Axis.horizontal,
                itemCount: widget.sliders.length,
                itemBuilder: (context, index) {
                  Sliders sliderData = widget.sliders[index];
                  return Padding(
                    padding: const EdgeInsetsDirectional.all(_margin),
                    child: Bouncing(
                      onTap: () {
                        callMethod(
                          context
                              .read<SliderImagesProvider>()
                              .currentSliderImageIndex,
                        );
                      },
                      // No outline: Figma 721:8734 has none, and the artwork
                      // carries its own edge.
                      child: ClipRRect(
                        borderRadius: _radius,
                        clipBehavior: Clip.antiAliasWithSaveLayer,
                        // cover, so the artwork reaches the rounded edge on
                        // every side. The slot is the design's 340:126, so a
                        // banner uploaded at that ratio is untouched; one that
                        // is not loses a little off its long axis instead of
                        // showing bars down the sides. Neither contain nor
                        // fitWidth can fill a fixed box without the upload
                        // already matching it.
                        child: setNetworkImg(
                          width: double.infinity,
                          height: double.infinity,
                          image: sliderData.imageUrl ?? "",
                          boxFit: BoxFit.cover,
                          borderRadius: _radius,
                        ),
                      ),
                    ),
                  );
                },
                onPageChanged: (value) {
                  context
                      .read<SliderImagesProvider>()
                      .setSliderCurrentIndexImage(value);
                },
              ),
            ),
            getSizedBox(height: Constant.size2),
            Consumer<SliderImagesProvider>(
              builder: (context, sliderImagesProvider, child) {
                return widget.sliders.length > 0
                    ? SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisAlignment: .center,
                          children: List.generate(widget.sliders.length, (
                            index,
                          ) {
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              height: Constant.size8,
                              width:
                                  sliderImagesProvider
                                          .currentSliderImageIndex ==
                                      index
                                  ? 20
                                  : 8,
                              margin: EdgeInsets.symmetric(
                                horizontal: Constant.size2,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: const BorderRadius.all(
                                  Radius.circular(10),
                                ),
                                color:
                                    sliderImagesProvider
                                            .currentSliderImageIndex ==
                                        index
                                    ? Theme.of(context).primaryColor
                                    : context.colors.foregroundPrimary,
                                shape: BoxShape.rectangle,
                              ),
                            );
                          }),
                        ),
                      )
                    : const SizedBox.shrink();
              },
            ),
            // Breathing room so the dots don't sit on top of the next card
            // (below-slider banner) directly beneath the slider.
            getSizedBox(height: Constant.size10),
          ],
        );
      },
    );
  }

  Future<void> callMethod(int index) async {
    {
      if (mounted) {
        if (widget.sliders[index].type == "slider_url") {
          if (await canLaunchUrl(
            Uri.parse(widget.sliders[index].sliderUrl ?? ""),
          )) {
            await launchUrl(
              Uri.parse(widget.sliders[index].sliderUrl ?? ""),
              mode: LaunchMode.externalApplication,
            );
          } else {
            throw 'Could not launch ${widget.sliders[index].sliderUrl}';
          }
        } else if (widget.sliders[index].type == "category") {
          /* Navigator.pushNamed(context, productListScreen, arguments: [
            "category",
            widget.sliders[index].typeId.toString(),
            widget.sliders[index].typeName
          ]); */
          if (widget.sliders[index].category!.hasChild!) {
            Navigator.pushNamed(
              context,
              categoryListScreen,
              arguments: [
                ScrollController(),
                widget.sliders[index].typeName,
                widget.sliders[index].typeId.toString(),
              ],
            );
          } else {
            Navigator.pushNamed(
              context,
              productListScreen,
              arguments: [
                "category",
                widget.sliders[index].typeId.toString(),
                widget.sliders[index].typeName,
              ],
            );
          }
        } else if (widget.sliders[index].type == "product") {
          Navigator.pushNamed(
            context,
            productDetailScreen,
            arguments: [
              widget.sliders[index].typeId.toString(),
              widget.sliders[index].typeName,
              null,
            ],
          );
        }
      }
    }
  }
}
