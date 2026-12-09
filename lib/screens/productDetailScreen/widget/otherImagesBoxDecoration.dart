import 'package:project/helper/utils/generalImports.dart';

getOtherImagesBoxDecoration({required BuildContext context, bool? isActive}) {
  return BoxDecoration(
    borderRadius: BorderRadius.circular(5),
    border: Border(
      left: BorderSide(
        width: 0.5,
        color: isActive == true
            ? context.colors.brandBackgroundDefault
            : context.colors.borderDefault,
      ),
      bottom: BorderSide(
        width: 0.5,
        color: isActive == true
            ? context.colors.brandBackgroundDefault
            : context.colors.borderDefault,
      ),
      top: BorderSide(
        width: 0.5,
        color: isActive == true
            ? context.colors.brandBackgroundDefault
            : context.colors.borderDefault,
      ),
      right: BorderSide(
        width: 0.5,
        color: isActive == true
            ? context.colors.brandBackgroundDefault
            : context.colors.borderDefault,
      ),
    ),
  );
}
