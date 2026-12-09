import 'package:project/helper/utils/generalImports.dart';

Widget buildDottedDivider(BuildContext context) {
  return Row(
    children: [
      getSizedBox(width: Constant.size20),
      Expanded(child: DashedDivider(height: 1)),
      CircleAvatar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        radius: 15,
        child: CustomTextLabel(
          jsonKey: or_Label,
          style: AppTypography.bodySmall.copyWith(
            color: context.colors.foregroundTertiary,
          ),
        ),
      ),
      Expanded(child: DashedDivider(height: 1)),
      getSizedBox(width: Constant.size20),
    ],
  );
}
