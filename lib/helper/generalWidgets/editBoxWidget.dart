import 'package:project/helper/utils/generalImports.dart';

Widget editBoxWidget(
  BuildContext context,
  TextEditingController edtController,
  Function validationFunction,
  String label,
  String errorLabel,
  TextInputType inputType, {
  Widget? tailIcon,
  Widget? leadingIcon,
  bool? isLastField,
  bool? isEditable = true,
  bool? isReadOnly,
  List<TextInputFormatter>? inputFormatters,
  TextInputAction? optionalTextInputAction,
  int? minLines,
  int? maxLines,
  int? maxLength,
  FloatingLabelBehavior? floatingLabelBehavior,
  Color? fillColor,
  bool? obscureText,
  FocusNode? focusNode,
  EdgeInsetsGeometry? contentPadding,
  double radius = 12,
}) {
  return Column(
    crossAxisAlignment: .start,
    children: [
      TextFormField(
        enabled: isEditable,
        readOnly: isReadOnly ?? false,
        style: TextStyle(color: context.colors.foregroundPrimary),
        maxLength: maxLength,
        // buildCounter: (context, {required currentLength, required isFocused, required maxLength}) => Container(),
        maxLines: maxLines,
        minLines: minLines,
        controller: edtController,
        obscureText: obscureText ?? false,
        // textInputAction: optionalTextInputAction ?? (isLastField == true ? TextInputAction.done : TextInputAction.next),
        decoration: InputDecoration(
          suffixIcon: tailIcon,
          counterStyle: TextStyle(color: context.colors.foregroundTertiary),
          alignLabelWithHint: false,
          fillColor: fillColor ?? Theme.of(context).cardColor,
          filled: true,
          prefixIcon: leadingIcon ?? null,
          // prefix: tailIcon ?? null,
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(radius)),
            borderSide: BorderSide(
              color: context.colors.brandBackgroundDefault,
              width: 1,
              style: BorderStyle.solid,
              strokeAlign: BorderSide.strokeAlignCenter,
            ),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(radius)),
            borderSide: BorderSide(
              color: const Color(0xffD8E0E6),
              width: 1,
              style: BorderStyle.solid,
              strokeAlign: BorderSide.strokeAlignCenter,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(radius)),
            borderSide: BorderSide(
              color: context.colors.statusErrorDefault,
              width: 1,
              style: BorderStyle.solid,
              strokeAlign: BorderSide.strokeAlignCenter,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(radius)),
            borderSide: BorderSide(
              color: const Color(0xffD8E0E6),
              width: 1,
              style: BorderStyle.solid,
              strokeAlign: BorderSide.strokeAlignCenter,
            ),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(radius)),
            borderSide: BorderSide(
              color: context.colors.foregroundTertiary.withValues(alpha: 0.5),
              width: 1,
              style: BorderStyle.solid,
              strokeAlign: BorderSide.strokeAlignCenter,
            ),
          ),
          labelText: label,
          labelStyle: TextStyle(color: context.colors.foregroundTertiary),
          isDense: true,
          contentPadding: contentPadding,
          floatingLabelStyle: WidgetStateTextStyle.resolveWith((
            Set<WidgetState> states,
          ) {
            final Color color = states.contains(WidgetState.error)
                ? Theme.of(context).colorScheme.error
                : context.colors.brandBackgroundDefault;
            return TextStyle(color: color);
          }),
          floatingLabelBehavior:
              floatingLabelBehavior ?? FloatingLabelBehavior.auto,
          floatingLabelAlignment: FloatingLabelAlignment.start,
        ),
        focusNode: focusNode /* ?? FocusNode() */,
        textInputAction: inputType == TextInputType.number
            ? TextInputAction.done
            : null,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        keyboardType: inputType,
        inputFormatters: inputFormatters ?? [],
        validator: (String? value) {
          return validationFunction(value ?? "") == null
              ? null
              : /* getTranslatedValue(context,  */ errorLabel /* ) */;
        },
      ),
    ],
  );
}
