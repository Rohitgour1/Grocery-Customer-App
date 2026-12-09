import 'package:project/helper/utils/generalImports.dart';

/// The app's bottom-sheet header (Figma "Top App Bar - Bottomsheet", node
/// 138:5081 / 127:2450): title on the left, a circular close button on the
/// right, on the surface colour with a bottom hairline. One widget for every
/// modal sheet's header so it can't drift between them.
///
/// Pass either [text] or [jsonKey] for the title, matching [CustomTextLabel]'s
/// own two ways of supplying text. [onClose] defaults to popping the sheet.
class BottomSheetTopBar extends StatelessWidget {
  final String? text;
  final String? jsonKey;
  final VoidCallback? onClose;

  const BottomSheetTopBar({super.key, this.text, this.jsonKey, this.onClose});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.surfaceDefault,
        border: Border(
          bottom: BorderSide(color: context.colors.borderSubtle),
        ),
      ),
      child: Row(
        spacing: 14,
        children: [
          Expanded(
            child: CustomTextLabel(
              text: text,
              jsonKey: jsonKey,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.titleMedium.copyWith(
                color: context.colors.foregroundPrimary,
              ),
            ),
          ),
          GestureDetector(
            onTap: onClose ?? () => Navigator.pop(context),
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: context.colors.surfaceSubtle,
                shape: BoxShape.circle,
              ),
              // closeIcon is a plus glyph — no bare cross ships in the app — so
              // it turns 45° to read as one, the same way the original export
              // was built.
              child: Transform.rotate(
                angle: pi / 4,
                child: defaultImg(
                  image: AppAssets.closeIcon,
                  height: 24,
                  width: 24,
                  iconColor: context.colors.foregroundPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
