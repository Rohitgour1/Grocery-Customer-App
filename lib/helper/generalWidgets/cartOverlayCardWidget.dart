import 'package:project/helper/utils/generalImports.dart';

/// Floating cart bar, in two sizes.
///
/// A brand pill pinned to the trailing edge. Minimized (Figma node 1985:9234)
/// it is the first few products in the cart as overlapping circles and an arrow
/// tile; expanded (Figma node 1985:7149) the cart total and item count sit
/// between them. Tapping anywhere opens the cart.
///
/// Which size it takes follows the scroll: expanded on the way down the page,
/// back to minimized on the way up, so it grows into view exactly when the
/// shopper is browsing past it and shrinks out of the way when they are heading
/// back to what they already read. Pass [scrollController] to get that; without
/// one the pill simply stays minimized.
///
/// Only mounted on screens pushed over the bottom navigation bar — the nav bar
/// has its own cart tab, so the tabs behind it do not need this.
class CartOverlay extends StatefulWidget {
  /// Clearance below the pill. 10 when it floats over a screen's own bottom
  /// edge; screens that float it above a pinned bar pass the design's 16.
  final double bottomGap;

  /// Scroll view the pill sizes itself against. Optional: a screen with no
  /// controller to hand keeps the minimized pill it had before.
  final ScrollController? scrollController;

  const CartOverlay({super.key, this.bottomGap = 10, this.scrollController});

  @override
  State<CartOverlay> createState() => _CartOverlayState();
}

class _CartOverlayState extends State<CartOverlay>
    with SingleTickerProviderStateMixin {
  /// Diameter of one product circle.
  static const double _thumb = 42;

  /// White ring around each circle, so overlapping photos stay separable.
  static const double _thumbRing = 2;

  /// How far each circle slides under the one after it. 42 - 28 leaves 14pt of
  /// each covered circle showing.
  static const double _overlap = 28;

  /// The stack is a glance, not a list: more than three reads as clutter and
  /// pushes the pill wide.
  static const int _maxThumbs = 3;

  /// Clearance from the trailing edge.
  static const double _endGap = 16;

  /// One resync at a time. Without this the mismatch below is still true on the
  /// next frame and every frame would queue another fetch.
  bool _fetching = false;

  /// How long the summary takes to unfold, and to fold back. One duration and
  /// one curve for both directions — the reverse is the forward played
  /// backwards, so closing cannot feel different from opening.
  static const Duration _openDuration = Duration(milliseconds: 250);

  /// Whether the total and item count are showing. Starts closed: the pill has
  /// to earn the width, and on arrival nothing has been scrolled yet.
  bool _expanded = false;

  /// Drives the summary's width and opacity together. Deliberately not
  /// [AnimatedSize] around a conditional child: that inserts the summary before
  /// opening but tears it out the instant closing starts, so the pill snapped
  /// to its narrow layout and then animated an empty box down after it. Holding
  /// the summary in the tree the whole time and animating a width factor over
  /// it makes the two directions the same motion, and drops the per-frame
  /// intrinsic measurement that made the close stutter.
  late final AnimationController _openController;
  late final Animation<double> _open;

  @override
  void initState() {
    super.initState();
    _openController = AnimationController(vsync: this, duration: _openDuration);
    _open = CurvedAnimation(parent: _openController, curve: Curves.easeInOut);
    widget.scrollController?.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant CartOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollController == widget.scrollController) return;
    oldWidget.scrollController?.removeListener(_onScroll);
    widget.scrollController?.addListener(_onScroll);
  }

  @override
  void dispose() {
    widget.scrollController?.removeListener(_onScroll);
    _openController.dispose();
    super.dispose();
  }

  /// Flip on scroll direction, not offset.
  ///
  /// `reverse` is the content travelling up the screen, i.e. the shopper moving
  /// *down* the page — that is the expand. `forward` is the way back to the top
  /// and closes it again. `idle` leaves whichever size it was: a settled list
  /// should not twitch.
  void _onScroll() {
    final ScrollController? controller = widget.scrollController;
    if (controller == null || !controller.hasClients || !mounted) return;

    final ScrollDirection direction = controller.position.userScrollDirection;
    if (direction == ScrollDirection.idle) return;

    final bool expanded = direction == ScrollDirection.reverse;
    if (expanded == _expanded) return;
    // No setState: the controller drives the transitions on its own ticker, so
    // rebuilding the whole pill — three cached network images included — on
    // every direction change would be work for nothing.
    _expanded = expanded;
    expanded ? _openController.forward() : _openController.reverse();
  }

  /// Pull the whole cart because the lines no longer match the item count.
  Future<void> _resync() async {
    if (_fetching || !mounted) return;
    _fetching = true;
    try {
      final CartProvider cartProvider = context.read<CartProvider>();
      if (Constant.session.isUserLoggedIn()) {
        await cartProvider.getCartListProvider(context: context);
      } else {
        await cartProvider.getGuestCartListProvider(context: context);
      }
    } finally {
      _fetching = false;
    }
  }

  /// Overlapping product circles, first item at the start edge and each later
  /// one drawn on top of it. [count] can outrun [items] for a frame or two
  /// after a write, so a circle with no image yet falls back to the placeholder.
  Widget _productsStack(BuildContext context, List<CartItem> items, int count) {
    final double step = _thumb - _overlap;

    return SizedBox(
      height: _thumb,
      width: _thumb + step * (count - 1),
      child: Stack(
        children: List.generate(count, (index) {
          return PositionedDirectional(
            start: step * index,
            child: Container(
              height: _thumb,
              width: _thumb,
              decoration: BoxDecoration(
                // Product cutouts are transparent PNGs, so they need a plate
                // to sit on or the brand fill shows through them.
                color: context.colors.brandForegroundInverse,
                shape: BoxShape.circle,
              ),
              // The ring that separates one circle from the one it overlaps
              // (Figma 1985:9234). Without it two photographs of similar colour
              // merged into a single blob at 14pt of overlap.
              //
              // Foreground, not `decoration`: a border there is painted before
              // the child, and `clipBehavior` clips the child to the outer
              // circle — stroke included — so a cover-fit photo paints straight
              // over the ring it is supposed to be separated by.
              foregroundDecoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: context.colors.brandForegroundInverse,
                  width: _thumbRing,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: setNetworkImg(
                image: index < items.length ? items[index].imageUrl : "",
                height: _thumb,
                width: _thumb,
                boxFit: BoxFit.cover,
              ),
            ),
          );
        }),
      ),
    );
  }

  /// Cart total over the item count. Always built; the width factor above is
  /// what decides how much of it you can see.
  ///
  /// Reads [CartProvider] rather than counting the lines: a write posts the new
  /// total and count straight from the response, so these two are the freshest
  /// numbers on the screen even while the thumbnails are still catching up.
  Widget _summary(BuildContext context, CartProvider cart) {
    final int count = cart.totalItemsCount;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        CustomTextLabel(
          text: cart.subTotal.toString().currency,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.labelLargeProminent.copyWith(
            color: context.colors.brandForegroundInverse,
          ),
        ),
        CustomTextLabel(
          text:
              "$count ${getTranslatedValue(context, count == 1 ? itemLabel : itemsLabel)}",
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.labelMedium.copyWith(
            // 80% per the design: the count is a footnote to the total, and a
            // second line at full white would compete with it.
            color: context.colors.brandForegroundInverse.withValues(alpha: 0.8),
          ),
        ),
      ],
    );
  }

  Widget _arrowTile(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        // White at 16% over the brand fill, per the design's stacked gradient.
        color: context.colors.brandForegroundInverse.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
      ),
      child: defaultImg(
        image: AppAssets.arrowRightIcon,
        height: 24,
        width: 24,
        iconColor: context.colors.brandForegroundInverse,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final CartProvider cartProvider = context.watch<CartProvider>();
    final int itemCount = cartProvider.totalItemsCount;
    if (itemCount <= 0) return const SizedBox.shrink();

    final List<CartItem> items = cartProvider.cartItems;

    // A cart write posts the new count and subtotal straight from the response
    // but leaves the lines untouched, so the thumbnails would keep showing the
    // previous cart — or nothing at all on the very first add. Pull the real
    // list once the frame is done; until it lands the circles hold placeholders.
    if (items.length != itemCount) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _resync());
    }

    return Align(
      alignment: AlignmentDirectional.bottomEnd,
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          end: _endGap,
          bottom: widget.bottomGap,
        ),
        child: GestureDetector(
          onTap: () => Navigator.pushNamed(context, cartScreen),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: context.colors.brandBackgroundDefault,
              borderRadius: BorderRadius.circular(16),
            ),
            // The pill sits in an Align pinned to the trailing edge, so the row
            // shrinking is the pill growing leftward. Nothing has to animate
            // the container itself.
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _productsStack(context, items, itemCount.clamp(1, _maxThumbs)),
                // 12 from the stack to whatever comes next. The design's second
                // gap, the 24 before the arrow, belongs to the summary and
                // folds away with it.
                getSizedBox(width: 12),
                _RevealWidth(
                  factor: _open,
                  child: FadeTransition(
                    opacity: _open,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(end: 24),
                      child: _summary(context, cartProvider),
                    ),
                  ),
                ),
                _arrowTile(context),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Reveals [child] horizontally, from none of its width at 0 to all of it at 1.
///
/// Deliberately not [SizeTransition]. That widget sets only a `widthFactor` on
/// its inner [Align] for the horizontal axis, and an Align with a null
/// `heightFactor` grows to whatever height it is offered — so anywhere the pill
/// sat under a bounded height, the row stretched to fill the screen and the
/// brand fill became a full-height slab. Pinning `heightFactor` to 1 keeps the
/// height the child's own, which is the only difference between the two.
class _RevealWidth extends StatelessWidget {
  final Animation<double> factor;
  final Widget child;

  const _RevealWidth({required this.factor, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: factor,
      // Rebuilt on every frame, so the subtree is passed through rather than
      // built inside the builder.
      child: child,
      builder: (BuildContext context, Widget? child) {
        return ClipRect(
          child: Align(
            // Pinned at the start, so the total is revealed the way it is read
            // rather than sliding out tail first.
            alignment: AlignmentDirectional.centerStart,
            widthFactor: factor.value.clamp(0.0, 1.0),
            heightFactor: 1,
            child: child,
          ),
        );
      },
    );
  }
}
