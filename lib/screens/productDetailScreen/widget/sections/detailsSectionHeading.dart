import 'package:project/helper/utils/generalImports.dart';

/// Product detail — shared section heading (Figma node 138:3192).
///
/// A 14px medium label with an optional trailing action ("View All >"). Used by
/// every "Details Container" section so the headings stay identical.
class DetailsSectionHeading extends StatelessWidget {
  /// Translation key for the heading label. Ignored when [text] is given.
  final String? jsonKey;

  /// Literal heading, for labels that arrive already translated from the API
  /// (attribute names) and so have no local translation key.
  final String? text;

  /// Trailing action label. When null the action is omitted entirely.
  final String? actionJsonKey;
  final VoidCallback? onAction;

  const DetailsSectionHeading({
    super.key,
    this.jsonKey,
    this.text,
    this.actionJsonKey,
    this.onAction,
  }) : assert(
         jsonKey != null || text != null,
         'DetailsSectionHeading needs either a jsonKey or a text',
       );

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 12,
      children: [
        Expanded(
          child: CustomTextLabel(
            text: text,
            jsonKey: text == null ? jsonKey : null,
            style: AppTypography.labelLarge.copyWith(
              color: context.colors.foregroundPrimary,
            ),
          ),
        ),
        if (actionJsonKey != null)
          GestureDetector(
            onTap: onAction,
            child: Row(
              spacing: 8,
              children: [
                CustomTextLabel(
                  jsonKey: actionJsonKey!,
                  style: AppTypography.labelLarge.copyWith(
                    color: context.colors.foregroundPrimary,
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: context.colors.foregroundPrimary,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
