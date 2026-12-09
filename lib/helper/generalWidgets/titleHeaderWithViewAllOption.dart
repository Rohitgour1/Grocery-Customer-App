import 'package:project/helper/utils/generalImports.dart';

/// Below this many items, a row's "See All" / "View All" is not offered.
///
/// One or two tiles are already the whole list, so the link led to a screen
/// showing exactly what the user could see — it read as more content that was
/// not there. Three is the first count where "all" can mean something the row
/// is not already showing.
const int minItemsToOfferViewAll = 3;

class TitleHeaderWithViewAllOption extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool showSeeAll;

  const TitleHeaderWithViewAllOption({
    super.key,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.showSeeAll = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: .spaceBetween,
      crossAxisAlignment: .start,
      children: [
        getSizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: CustomTextLabel(
                      text: title,
                      softWrap: true,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleMedium.copyWith(
                        color: context.colors.foregroundPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              if (subtitle != null) ...[
                getSizedBox(height: Constant.size5),
                Padding(
                  padding: EdgeInsetsDirectional.only(start: 1),
                  child: CustomTextLabel(
                    jsonKey: subtitle,
                    softWrap: true,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyMedium.copyWith(
                      color: context.colors.foregroundTertiary,
                    ),
                  ),
                ),
              ],
              SizedBox(height: 7),
            ],
          ),
        ),
        if (showSeeAll)
          GestureDetector(
            onTap: onTap,
            child: Row(
              children: [
                CustomTextLabel(
                  jsonKey: seeAllLabel,
                  softWrap: true,
                  style: AppTypography.bodyMedium.copyWith(
                    color: context.colors.foregroundPrimary,
                  ),
                ),
                getSizedBox(width: 5),
                Directionality(
                  textDirection: Directionality.of(context),
                  child: Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? Icons.arrow_circle_left
                        : Icons.arrow_circle_right,
                    color: context.colors.brandBackgroundDefault,
                  ),
                ),
              ],
            ),
          ),
        getSizedBox(width: 15),
      ],
    );
  }
}
