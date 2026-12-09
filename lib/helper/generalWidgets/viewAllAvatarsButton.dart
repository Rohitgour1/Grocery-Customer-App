import 'package:project/helper/utils/generalImports.dart';

/// Home redesign - global "View All" pill button.
///
/// Pixel-perfect implementation of the Figma "Button Medium" (node 2288:8837):
/// a white rounded pill with a stack of overlapping circular product avatars,
/// a "{count}+" count circle, and a "View All" label with a trailing arrow.
///
/// Reusable across every section/list footer that needs a "view all" action.
class ViewAllAvatarsButton extends StatelessWidget {
  /// Product (or any) image urls used for the avatar stack.
  final List<String> imageUrls;

  /// Total count shown inside the last (count) circle, e.g. 12 -> "12+".
  final int count;

  final VoidCallback onTap;

  /// Label shown next to the arrow. Defaults to the "view_more" translation
  /// (Figma "Button Medium").
  final String labelJsonKey;

  const ViewAllAvatarsButton({
    super.key,
    required this.imageUrls,
    required this.count,
    required this.onTap,
    this.labelJsonKey = viewMoreLabel,
  });

  static const double _circleSize = 32;
  static const double _overlap = 12;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        // Surface/Subtle on Border/Subtle, the design's own pair. Both are
        // Kigen semantics, so they already flip with the theme — the earlier
        // cardColor + 15% foreground stand-in predates those tokens and read a
        // shade too dark against the section behind it.
        decoration: BoxDecoration(
          color: context.colors.surfaceSubtle,
          border: Border.all(color: context.colors.borderSubtle),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildAvatarStack(context),
            // 16 between the stack and the label group; the 12s inside the
            // stack are its own overlap (Figma 69:2465).
            getSizedBox(width: 16),
            // label/large (14 / 500), not title/small (14 / 700): this is a
            // quiet secondary action sitting under a section, and the bold cut
            // made it compete with the section heading above it.
            CustomTextLabel(
              jsonKey: labelJsonKey,
              style: AppTypography.labelLarge.copyWith(
                color: context.colors.foregroundPrimary,
              ),
            ),
            getSizedBox(width: 6),
            // Figma's `vuesax/linear/arrow-right` at 18. This was a Material
            // `arrow_forward_ios` standing in for it, which is a heavier cut at
            // a different size.
            defaultImg(
              image: AppAssets.chevronRightIcon,
              height: 18,
              width: 18,
              iconColor: context.colors.foregroundPrimary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatarStack(BuildContext context) {
    // Up to 3 circles total. The LAST available image backs the count circle;
    // the earlier images are plain avatars. Splitting this way means the count
    // circle always shows a product image (never a black/plain bg) when any
    // image exists, and no image is reused across circles (no duplicates).
    final List<String> images = imageUrls.take(3).toList();
    final List<String> avatars = images.length > 1
        ? images.sublist(0, images.length - 1)
        : <String>[];
    final String countImage = images.isNotEmpty ? images.last : "";

    final List<Widget> layers = [];
    for (int i = 0; i < avatars.length; i++) {
      layers.add(
        PositionedDirectional(
          start: i * _overlap,
          child: _circle(context, child: _avatarImage(avatars[i])),
        ),
      );
    }
    layers.add(
      PositionedDirectional(
        start: avatars.length * _overlap,
        child: _circle(context, child: _countCircle(context, countImage)),
      ),
    );

    final double width = avatars.length * _overlap + _circleSize;
    return SizedBox(
      width: width,
      height: _circleSize,
      child: Stack(children: layers),
    );
  }

  Widget _circle(BuildContext context, {required Widget child}) {
    return Container(
      width: _circleSize,
      height: _circleSize,
      // `Border/Subtle` and `Surface/Subtle`, the pair the pill itself uses, so
      // the ring separating overlapping avatars follows the theme. Hardcoded
      // white worked on the light pill and drew a bright halo on the dark one.
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: context.colors.surfaceSubtle,
        border: Border.all(color: context.colors.borderSubtle, width: 1.5),
      ),
      child: ClipOval(child: child),
    );
  }

  Widget _avatarImage(String url) {
    return setNetworkImg(
      image: url,
      boxFit: BoxFit.cover,
      height: _circleSize,
      width: _circleSize,
    );
  }

  Widget _countCircle(BuildContext context, String url) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (url.isNotEmpty)
          _avatarImage(url)
        else
          Container(color: context.colors.primitives.neutral900),
        // Figma draws no scrim, but its mock photo happens to be dark. A real
        // catalogue shot is usually pale, and `foreground/inverse` on top of
        // one is unreadable — this keeps the count legible whatever loads
        // behind it.
        Container(color: Colors.black.withValues(alpha: 0.45)),
        Center(
          child: CustomTextLabel(
            text: "$count+",
            // `eGrocer/label/medium` — 12 Medium.
            //
            // Off the primitive ramp rather than `foreground/inverse`, which is
            // what Figma names: that token is near-black in dark mode, and it
            // sits on the scrim above, which is dark in both. The scrim is the
            // background here, not the theme, so the text follows the scrim.
            style: AppTypography.labelMedium.copyWith(
              color: context.colors.primitives.neutral50,
            ),
          ),
        ),
      ],
    );
  }
}
