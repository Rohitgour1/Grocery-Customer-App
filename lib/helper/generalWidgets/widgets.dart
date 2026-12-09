import 'package:project/helper/utils/generalImports.dart';

Widget gradientBtnWidget(
  BuildContext context,
  double borderRadius, {
  required Function callback,
  String title = "",
  Widget? otherWidgets,
  double? height,
  double? width,
  Color? color,
  bool enabled = true,
}) {
  return GestureDetector(
    onTap: () {
      if (enabled) callback();
    },
    child: Container(
      height: height ?? 45,
      width: width,
      alignment: Alignment.center,
      decoration: DesignConfig.boxDecoration(
        enabled
            ? (color ?? context.colors.brandBackgroundDefault)
            : context.colors.foregroundTertiary.withValues(alpha: 0.45),
        borderRadius,
      ),
      child: otherWidgets ??= Padding(
        padding: EdgeInsetsDirectional.only(start: 10, end: 10),
        child: CustomTextLabel(
          text: title,
          softWrap: true,
          maxLines: 1,
          style: AppTypography.bodyLarge.copyWith(
            color: Colors.white,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    ),
  );
}

Widget darkBtnWidget(
  BuildContext context, {
  required String title,
  required Function callback,
  double borderRadius = 10,
  double? height,
  double? width,
  bool enabled = true,
  Widget? otherWidgets,
  List<BoxShadow>? boxShadow,
}) {
  final Color bgColor = enabled
      ? context.colors.brandBackgroundDefault
      : context.colors.foregroundTertiary.withValues(alpha: 0.45);
  final Color textColor = enabled ? Colors.white : Theme.of(context).cardColor;
  return GestureDetector(
    onTap: () {
      if (enabled) callback();
    },
    child: Container(
      height: height ?? 50,
      width: width,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: boxShadow,
      ),
      child:
          otherWidgets ??
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 10, end: 10),
            child: CustomTextLabel(
              text: title,
              softWrap: true,
              maxLines: 1,
              style: AppTypography.titleMedium.copyWith(
                color: textColor,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
    ),
  );
}

String storageUrl(String path) {
  final String value = path.trim();
  // Null columns decode to "null"; `/storage/null` returns 200 HTML, which
  // CachedNetworkImage fails on as "Invalid image data".
  if (value.isEmpty || value.toLowerCase() == "null") return "";
  if (value.contains("http")) return value;
  return "${Constant.hostUrl}storage/$value";
}

/// Decode cap: print-size uploads (3840px ≈ 52MB decoded each) otherwise
/// exhaust the heap; nothing here displays wider than 1080px.
const int _maxDecodeWidth = 1080;

Widget setNetworkImg({
  double? height,
  double? width,
  // Not AppAssets.placeholderIcon: host-prefixed it becomes a /storage/ url
  // that returns 200 HTML. Empty takes the local placeholder instead.
  String image = '',
  Color? iconColor,
  BoxFit? boxFit,
  BorderRadius? borderRadius,
}) {
  image = storageUrl(image);

  return image.trim().isEmpty
      ? defaultImg(
          image: AppAssets.placeholderIcon,
          height: height,
          width: width,
          boxFit: boxFit,
        )
      // One image provider per url: a second one read the cache file mid-write
      // ("Invalid image data") and doubled decoded memory.
      : ClipRRect(
          borderRadius: borderRadius ?? BorderRadius.zero,
          // Callers size the image through this box.
          child: SizedBox(
            height: height,
            width: width,
            child: CachedNetworkImage(
              imageUrl: image,
              height: height,
              width: width,
              fit: boxFit,
              // Display-size decode; full-size photo grids get the app killed.
              memCacheWidth: _maxDecodeWidth,
              placeholder: (context, url) =>
                  defaultImg(image: AppAssets.placeholderIcon, boxFit: boxFit),
              errorWidget: (context, url, error) =>
                  defaultImg(image: AppAssets.placeholderIcon, boxFit: boxFit),
              errorListener: (error) {
                debugPrint('Image load failed for $image: $error');
              },
            ),
          ),
        );
}

Widget setNetworkSvgImg({
  required String url,
  double? height,
  double? width,
  Color? iconColor,
  BoxFit boxFit = BoxFit.contain,
}) {
  final String u = url.trim();
  if (u.isEmpty) {
    return defaultImg(
      image: '',
      height: height,
      width: width,
      iconColor: iconColor,
      boxFit: boxFit,
    );
  }
  if (u.toLowerCase().contains(".svg")) {
    return SvgPicture.network(
      u,
      height: height,
      width: width,
      fit: boxFit,
      colorFilter: iconColor != null
          ? ColorFilter.mode(iconColor, BlendMode.srcIn)
          : null,
      placeholderBuilder: (_) => defaultImg(
        image: '',
        height: height,
        width: width,
        iconColor: iconColor,
        boxFit: boxFit,
      ),
    );
  }
  return setNetworkImg(image: u, height: height, width: width, boxFit: boxFit);
}

/// True when the cart was cleared and the item added.
Future<bool> showSellerMismatchDialog({
  required BuildContext context,
  required String productId,
  required String productVariantId,
  required String sellerId,
  required int quantity,
  required bool isUnlimitedStock,
  required double maximumAllowedQuantity,
  required double availableStock,
  String from = "",

  List<AddonOption>? selectedAddons,
}) async {
  final CartListProvider cartListProvider = context.read<CartListProvider>();

  final bool? added = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) => AlertDialog(
      surfaceTintColor: Colors.transparent,
      backgroundColor: Theme.of(dialogContext).cardColor,
      content: CustomTextLabel(
        jsonKey: sellerMismatchItemLabel,
        softWrap: true,
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: CustomTextLabel(
            jsonKey: cancelLabel,
            softWrap: true,
            style: TextStyle(color: dialogContext.colors.foregroundPrimary),
          ),
        ),
        TextButton(
          onPressed: () async {
            await cartListProvider.clearCart(context: dialogContext);
            if (!dialogContext.mounted) return;

            // Via setQuantity so a guest retry hits the guest endpoint.
            final CartWriteResult retry = await cartListProvider.setQuantity(
              context: dialogContext,
              productId: productId,
              productVariantId: productVariantId,
              sellerId: sellerId,
              quantity: quantity,
              isUnlimitedStock: isUnlimitedStock,
              maximumAllowedQuantity: maximumAllowedQuantity,
              availableStock: availableStock,
              from: from,
              selectedAddons: selectedAddons,
            );

            if (dialogContext.mounted) {
              Navigator.pop(dialogContext, retry == CartWriteResult.added);
            }
          },
          child: CustomTextLabel(
            jsonKey: okLabel,
            softWrap: true,
            style: TextStyle(
              color: dialogContext.colors.brandBackgroundDefault,
            ),
          ),
        ),
      ],
    ),
  );

  return added ?? false;
}

Widget defaultImg({
  double? height,
  double? width,
  required String image,
  Color? iconColor,
  BoxFit? boxFit,
  EdgeInsetsDirectional? padding,
  bool? requiredRTL = true,
  bool useThemeColors = true,
}) {
  // Empty name builds "assets/svg/.svg" and throws; this also runs as the
  // placeholder while network SVGs load.
  if (image.trim().isEmpty) {
    return SizedBox(height: height, width: width);
  }
  return Padding(
    padding: padding ?? const EdgeInsets.all(0),
    child: SvgPicture.asset(
      Constant.getAssetsPath(1, image),
      width: width,
      height: height,
      colorFilter: iconColor != null
          ? ColorFilter.mode(iconColor, BlendMode.srcIn)
          : null,
      // Recolours brand stops to the live theme; fallback keeps file colours.
      colorMapper: useThemeColors
          ? navigatorKey.currentContext?.colors.svgMapper ??
                KigenSvgColorMapper.fallback
          : KigenSvgColorMapper.fallback,
      fit: boxFit ?? BoxFit.contain,
      matchTextDirection: requiredRTL ?? true,
    ),
  );
}

Widget getSizedBox({double? height, double? width, Widget? child}) {
  return SizedBox(height: height ?? 0, width: width ?? 0, child: child);
}

Widget getDivider({
  Color? color,
  double? endIndent,
  double? height,
  double? indent,
  double? thickness,
}) {
  return Divider(
    color: color ?? navigatorKey.currentContext!.colors.foregroundTertiary,
    endIndent: endIndent ?? 0,
    indent: indent ?? 0,
    height: height,
    thickness: thickness,
  );
}

Widget gradientDividerWidget(
  BuildContext context, {
  String? jsonKey,
  String? text,
  TextStyle? textStyle,
  double thickness = 1,
  double spacing = 12,
}) {
  final bool isDark = Theme.of(context).brightness == Brightness.dark;
  final Color lineColor = isDark
      ? Colors.white.withValues(alpha: 0.25)
      : const Color(0xffDADADA);

  Widget fadeLine({required bool fadeToRight}) {
    return Expanded(
      child: Container(
        height: thickness,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: AlignmentDirectional.centerStart,
            end: AlignmentDirectional.centerEnd,
            colors: fadeToRight
                ? [lineColor, lineColor.withValues(alpha: 0.0)]
                : [lineColor.withValues(alpha: 0.0), lineColor],
          ),
        ),
      ),
    );
  }

  return Row(
    children: [
      fadeLine(fadeToRight: false),
      Padding(
        padding: EdgeInsetsDirectional.only(start: spacing, end: spacing),
        child: text != null
            ? Text(text, style: textStyle)
            : CustomTextLabel(
                jsonKey: jsonKey ?? "",
                style:
                    textStyle ??
                    AppTypography.titleSmall.copyWith(
                      color: context.colors.foregroundTertiary,
                    ),
              ),
      ),
      fadeLine(fadeToRight: true),
    ],
  );
}

class FieldTokens {
  FieldTokens._();

  /// Text fields reach this via [vPad] (20 line box + 2×14);
  /// phone boxes use it directly.
  static const double height = 48;
  static const double radius = 12;
  static const double hPad = 16;
  static const double vPad = 14;
  static const double idleBorderWidth = 1;
  static const double focusBorderWidth = 1.4;

  static bool _dark(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark;

  static Color idleFill(BuildContext c) =>
      _dark(c) ? Colors.white.withValues(alpha: 0.05) : Colors.white;

  static Color focusFill(BuildContext c) =>
      _dark(c) ? Colors.white.withValues(alpha: 0.09) : Colors.white;

  static Color idleBorder(BuildContext c) =>
      _dark(c) ? Colors.white.withValues(alpha: 0.12) : const Color(0xffD7D7D7);

  static Color filledBorder(BuildContext c) =>
      _dark(c) ? Colors.white.withValues(alpha: 0.12) : const Color(0xffE8E8E8);

  static Color focusBorder(BuildContext c) => c.colors.brandBackgroundDefault;

  static Color iconColor(BuildContext c) => c.colors.foregroundTertiary;
}

Widget premiumTextFieldWidget(
  BuildContext context, {
  required TextEditingController controller,
  required String hint,
  Function? validation,
  String? errorLabel,
  IconData? prefixIcon,
  Widget? prefixWidget,
  Widget? suffixIcon,
  TextInputType keyboardType = TextInputType.text,
  bool obscureText = false,
  List<TextInputFormatter>? inputFormatters,
  TextInputAction? textInputAction,
  FocusNode? focusNode,
  int maxLines = 1,
  Iterable<String>? autofillHints,
  double radius = FieldTokens.radius,
  bool enabled = true,
  double verticalPadding = FieldTokens.vPad,
}) {
  return _PremiumTextField(
    controller: controller,
    hint: hint,
    validation: validation,
    errorLabel: errorLabel,
    prefixIcon: prefixIcon,
    prefixWidget: prefixWidget,
    suffixIcon: suffixIcon,
    keyboardType: keyboardType,
    obscureText: obscureText,
    inputFormatters: inputFormatters,
    textInputAction: textInputAction,
    focusNode: focusNode,
    maxLines: maxLines,
    autofillHints: autofillHints,
    radius: radius,
    enabled: enabled,
    verticalPadding: verticalPadding,
  );
}

class _PremiumTextField extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final Function? validation;
  final String? errorLabel;
  final IconData? prefixIcon;
  final Widget? prefixWidget;
  final Widget? suffixIcon;
  final TextInputType keyboardType;
  final bool obscureText;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;
  final FocusNode? focusNode;
  final int maxLines;
  final Iterable<String>? autofillHints;
  final double radius;
  final bool enabled;
  final double verticalPadding;

  const _PremiumTextField({
    required this.controller,
    required this.hint,
    this.validation,
    this.errorLabel,
    this.prefixIcon,
    this.prefixWidget,
    this.suffixIcon,
    required this.keyboardType,
    required this.obscureText,
    this.inputFormatters,
    this.textInputAction,
    this.focusNode,
    required this.maxLines,
    this.autofillHints,
    required this.radius,
    required this.enabled,
    required this.verticalPadding,
  });

  @override
  State<_PremiumTextField> createState() => _PremiumTextFieldState();
}

class _PremiumTextFieldState extends State<_PremiumTextField> {
  late final FocusNode _focusNode;
  bool _ownsNode = false;
  bool _focused = false;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    if (widget.focusNode != null) {
      _focusNode = widget.focusNode!;
    } else {
      _focusNode = FocusNode();
      _ownsNode = true;
    }
    _focusNode.addListener(_onFocusChange);
    _hasText = widget.controller.text.isNotEmpty;
    widget.controller.addListener(_onTextChange);
  }

  void _onFocusChange() {
    if (_focused != _focusNode.hasFocus) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  void _onTextChange() {
    final bool has = widget.controller.text.isNotEmpty;
    if (has != _hasText) setState(() => _hasText = has);
  }

  // Parent may swap the controller after build (prefilled create-account);
  // move the listener and re-read the filled state.
  @override
  void didUpdateWidget(covariant _PremiumTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onTextChange);
      widget.controller.addListener(_onTextChange);
      _hasText = widget.controller.text.isNotEmpty;
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    widget.controller.removeListener(_onTextChange);
    if (_ownsNode) _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool active = _focused || _hasText;
    final Color fill = active
        ? FieldTokens.focusFill(context)
        : FieldTokens.idleFill(context);

    final Color idleBorder = _hasText
        ? FieldTokens.filledBorder(context)
        : FieldTokens.idleBorder(context);
    final Color iconColor = FieldTokens.iconColor(context);

    OutlineInputBorder lineBorder(Color c, double w) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(widget.radius),
      borderSide: BorderSide(color: c, width: w),
    );

    return TextFormField(
      controller: widget.controller,
      focusNode: _focusNode,
      enabled: widget.enabled,
      obscureText: widget.obscureText,
      keyboardType: widget.keyboardType,
      maxLines: widget.maxLines,
      autofillHints: widget.autofillHints,
      textInputAction: widget.textInputAction,
      cursorColor: context.colors.brandBackgroundDefault,
      inputFormatters: widget.inputFormatters ?? [],
      autovalidateMode: AutovalidateMode.onUserInteraction,
      style: AppTypography.titleSmall.copyWith(
        color: context.colors.foregroundPrimary,
      ),
      validator: (value) => widget.validation == null
          ? null
          : (widget.validation!(value ?? "") == null
                ? null
                : widget.errorLabel),
      decoration: InputDecoration(
        filled: true,
        fillColor: fill,
        isDense: true,
        contentPadding: EdgeInsets.symmetric(
          horizontal: FieldTokens.hPad,
          vertical: widget.verticalPadding,
        ),
        hintText: widget.hint,
        hintStyle: AppTypography.bodyMedium.copyWith(color: iconColor),
        prefixIcon: widget.prefixWidget != null
            ? Padding(
                padding: const EdgeInsetsDirectional.only(start: 16, end: 12),
                child: widget.prefixWidget,
              )
            : widget.prefixIcon == null
            ? null
            : Padding(
                padding: const EdgeInsetsDirectional.only(start: 16, end: 12),
                child: Icon(widget.prefixIcon, color: iconColor, size: 22),
              ),
        prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        suffixIcon: widget.suffixIcon,
        enabledBorder: lineBorder(idleBorder, FieldTokens.idleBorderWidth),
        disabledBorder: lineBorder(idleBorder, FieldTokens.idleBorderWidth),
        border: lineBorder(idleBorder, FieldTokens.idleBorderWidth),
        focusedBorder: lineBorder(
          FieldTokens.focusBorder(context),
          FieldTokens.focusBorderWidth,
        ),
        errorBorder: lineBorder(
          context.colors.statusErrorDefault,
          FieldTokens.idleBorderWidth,
        ),
        focusedErrorBorder: lineBorder(
          context.colors.statusErrorDefault,
          FieldTokens.focusBorderWidth,
        ),
        errorStyle: AppTypography.bodySmall.copyWith(
          color: context.colors.statusErrorDefault,
        ),
      ),
    );
  }
}

Widget premiumPhoneInputField(
  BuildContext context, {
  required TextEditingController controller,
  required String hintText,
  required void Function(CountryCode?) onCountryChanged,
  String? initialSelection,
  String? Function(String?)? validator,
  FocusNode? focusNode,
  bool isLoading = false,
  bool countryEnabled = true,
  bool fieldEnabled = true,
  Iterable<String>? autofillHints = const [AutofillHints.telephoneNumber],
}) {
  return _PremiumPhoneInput(
    controller: controller,
    hintText: hintText,
    onCountryChanged: onCountryChanged,
    initialSelection: initialSelection,
    validator: validator,
    focusNode: focusNode,
    isLoading: isLoading,
    countryEnabled: countryEnabled,
    fieldEnabled: fieldEnabled,
    autofillHints: autofillHints,
  );
}

class _PremiumPhoneInput extends StatefulWidget {
  final TextEditingController controller;
  final String hintText;
  final void Function(CountryCode?) onCountryChanged;
  final String? initialSelection;
  final String? Function(String?)? validator;
  final FocusNode? focusNode;
  final bool isLoading;
  final bool countryEnabled;
  final bool fieldEnabled;
  final Iterable<String>? autofillHints;

  const _PremiumPhoneInput({
    required this.controller,
    required this.hintText,
    required this.onCountryChanged,
    this.initialSelection,
    this.validator,
    this.focusNode,
    required this.isLoading,
    required this.countryEnabled,
    required this.fieldEnabled,
    this.autofillHints,
  });

  @override
  State<_PremiumPhoneInput> createState() => _PremiumPhoneInputState();
}

class _PremiumPhoneInputState extends State<_PremiumPhoneInput> {
  bool _focused = false;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _hasText = widget.controller.text.isNotEmpty;
    widget.controller.addListener(_onTextChange);
  }

  void _onTextChange() {
    final bool has = widget.controller.text.isNotEmpty;
    if (has != _hasText) setState(() => _hasText = has);
  }

  // Parent may swap the controller after build; rebind so a prefilled number
  // counts as filled.
  @override
  void didUpdateWidget(covariant _PremiumPhoneInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onTextChange);
      widget.controller.addListener(_onTextChange);
      _hasText = widget.controller.text.isNotEmpty;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color idleFill = FieldTokens.idleFill(context);
    final Color idleBorder = FieldTokens.idleBorder(context);
    // The country box always holds a dial code, so it always renders filled.
    final Color filledFill = FieldTokens.focusFill(context);
    final Color filledBorder = FieldTokens.filledBorder(context);

    OutlineInputBorder lineBorder(Color c, double w) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(FieldTokens.radius),
      borderSide: BorderSide(color: c, width: w),
    );

    return Row(
      // start, not center: a validation error under the phone box must not
      // push the country box off-centre.
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IgnorePointer(
          ignoring: widget.isLoading || !widget.countryEnabled,
          child: Container(
            height: FieldTokens.height,
            decoration: BoxDecoration(
              color: filledFill,
              borderRadius: BorderRadius.circular(FieldTokens.radius),
              border: Border.all(
                color: filledBorder,
                width: FieldTokens.idleBorderWidth,
              ),
            ),
            padding: const EdgeInsets.only(left: 10, right: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CountryCodePicker(
                  flagWidth: 22,
                  enabled: widget.countryEnabled,
                  builder: (code) => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (code?.flagUri != null)
                        Image.asset(
                          code!.flagUri!,
                          package: 'country_code_picker',
                          width: 22,
                        ),
                      const SizedBox(width: 6),
                      Text(
                        code?.dialCode ?? '',
                        style: AppTypography.titleSmall.copyWith(
                          color: context.colors.foregroundPrimary,
                        ),
                      ),
                      if (widget.countryEnabled) ...[
                        const SizedBox(width: 2),
                        Icon(
                          Icons.keyboard_arrow_down,
                          color: Colors.black,
                          size: 18,
                        ),
                      ] else
                        const SizedBox(width: 4),
                    ],
                  ),
                  headerTextStyle: Theme.of(context).textTheme.titleMedium!
                      .merge(
                        TextStyle(color: context.colors.foregroundPrimary),
                      ),
                  onInit: (countryCode) => widget.onCountryChanged(countryCode),
                  closeIcon: Icon(
                    Icons.close,
                    color: context.colors.foregroundPrimary,
                  ),
                  onChanged: (countryCode) =>
                      widget.onCountryChanged(countryCode),
                  initialSelection:
                      widget.initialSelection ?? Constant.initialCountryCode,
                  textOverflow: TextOverflow.ellipsis,
                  backgroundColor: Theme.of(context).cardColor,
                  dialogBackgroundColor: Theme.of(context).cardColor,
                  dialogSize: Size(context.width, context.height),
                  barrierColor: context.colors.foregroundTertiary,
                  padding: EdgeInsets.zero,
                  searchDecoration: InputDecoration(
                    iconColor: context.colors.foregroundTertiary,
                    fillColor: Theme.of(context).cardColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: context.colors.foregroundTertiary,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: context.colors.foregroundTertiary,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: context.colors.foregroundTertiary,
                      ),
                    ),
                    prefixIconConstraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 20,
                    ),
                    prefixIcon: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: defaultImg(
                        image: AppAssets.searchIcon,
                        iconColor: context.colors.foregroundPrimary,
                        height: 24,
                        width: 24,
                      ),
                    ),
                  ),
                  searchStyle: TextStyle(
                    color: context.colors.foregroundTertiary,
                  ),
                  dialogTextStyle: TextStyle(
                    color: context.colors.foregroundPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(width: 16),

        Expanded(
          child: Focus(
            canRequestFocus: false,
            onFocusChange: (hasFocus) {
              if (mounted && hasFocus != _focused) {
                setState(() => _focused = hasFocus);
              }
            },
            child: TextFormField(
              controller: widget.controller,
              focusNode: widget.focusNode,
              enabled: widget.fieldEnabled,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(15),
              ],
              autovalidateMode: AutovalidateMode.onUserInteraction,
              textInputAction: TextInputAction.done,
              cursorColor: context.colors.brandBackgroundDefault,
              textAlignVertical: TextAlignVertical.center,
              autofillHints: widget.autofillHints,
              style: AppTypography.titleSmall.copyWith(
                color: context.colors.foregroundPrimary,
              ),
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: (_focused || _hasText) ? filledFill : idleFill,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: FieldTokens.hPad,
                  vertical: FieldTokens.vPad,
                ),
                hintText: widget.hintText,
                hintStyle: AppTypography.titleSmall.copyWith(
                  color: context.colors.foregroundTertiary,
                ),
                enabledBorder: lineBorder(
                  _hasText ? filledBorder : idleBorder,
                  FieldTokens.idleBorderWidth,
                ),
                disabledBorder: lineBorder(
                  _hasText ? filledBorder : idleBorder,
                  FieldTokens.idleBorderWidth,
                ),
                border: lineBorder(
                  _hasText ? filledBorder : idleBorder,
                  FieldTokens.idleBorderWidth,
                ),
                focusedBorder: lineBorder(
                  FieldTokens.focusBorder(context),
                  FieldTokens.focusBorderWidth,
                ),
                errorBorder: lineBorder(
                  context.colors.statusErrorDefault,
                  FieldTokens.idleBorderWidth,
                ),
                focusedErrorBorder: lineBorder(
                  context.colors.statusErrorDefault,
                  FieldTokens.focusBorderWidth,
                ),
                errorStyle: AppTypography.bodySmall.copyWith(
                  color: context.colors.statusErrorDefault,
                ),
              ),
              validator: widget.validator,
            ),
          ),
        ),
      ],
    );
  }
}

Widget getLoadingIndicator() {
  return CircularProgressIndicator(
    backgroundColor: Colors.transparent,
    color: navigatorKey.currentContext!.colors.brandBackgroundDefault,
    strokeWidth: 2,
  );
}

Widget getCategoryShimmer({
  required BuildContext context,
  int? count,
  EdgeInsets? padding,
}) {
  return GridView.builder(
    itemCount: count,
    padding:
        padding ??
        EdgeInsets.symmetric(
          horizontal: Constant.size10,
          vertical: Constant.size10,
        ),
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    itemBuilder: (BuildContext context, int index) {
      return CustomShimmer(
        width: context.width,
        height: context.height,
        borderRadius: 8,
      );
    },
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      childAspectRatio: 0.8,
      crossAxisCount: 3,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
    ),
  );
}

Widget getRatingPhotosShimmer({
  required BuildContext context,
  int? count,
  EdgeInsets? padding,
}) {
  return GridView.builder(
    itemCount: count,
    padding:
        padding ??
        EdgeInsets.symmetric(
          horizontal: Constant.size10,
          vertical: Constant.size10,
        ),
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    itemBuilder: (BuildContext context, int index) {
      return CustomShimmer(
        width: context.width,
        height: context.height,
        borderRadius: 8,
      );
    },
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      childAspectRatio: 0.8,
      crossAxisCount: 3,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
    ),
  );
}

Widget getBrandShimmer({
  required BuildContext context,
  int? count,
  EdgeInsets? padding,
}) {
  return GridView.builder(
    itemCount: count,
    padding:
        padding ??
        EdgeInsets.symmetric(
          horizontal: Constant.size10,
          vertical: Constant.size10,
        ),
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    itemBuilder: (BuildContext context, int index) {
      return CustomShimmer(
        width: context.width,
        height: context.height,
        borderRadius: 8,
      );
    },
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      childAspectRatio: 0.8,
      crossAxisCount: 3,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
    ),
  );
}

Widget getSellerShimmer({
  required BuildContext context,
  int? count,
  EdgeInsets? padding,
}) {
  return GridView.builder(
    itemCount: count,
    padding:
        padding ??
        EdgeInsets.symmetric(
          horizontal: Constant.size10,
          vertical: Constant.size10,
        ),
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    itemBuilder: (BuildContext context, int index) {
      return CustomShimmer(
        width: context.width,
        height: context.height,
        borderRadius: 8,
      );
    },
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      childAspectRatio: 0.8,
      crossAxisCount: 3,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
    ),
  );
}

AppBar getAppBar({
  required BuildContext context,
  bool? centerTitle,
  required Widget title,
  List<Widget>? actions,
  Color? backgroundColor,
  bool? showBackButton,
  GestureTapCallback? onTap,

  Widget? leading,

  /// AppBar clips a wider leading widget instead of growing; widen for chips.
  double? leadingWidth,
  Border? shape,

  double? toolbarHeight,

  double titleGap = 10,
}) {
  return AppBar(
    shape: shape,
    toolbarHeight: toolbarHeight,
    leadingWidth: leadingWidth,
    leading: showBackButton ?? true
        ? (leading ?? _defaultBackButton(context, onTap))
        : null,
    automaticallyImplyLeading: true,
    elevation: 0,
    titleSpacing: 0,
    title: Row(
      children: [
        if (showBackButton == false || !Navigator.of(context).canPop())
          getSizedBox(width: titleGap),
        Expanded(child: title),
      ],
    ),
    centerTitle: centerTitle ?? false,
    surfaceTintColor: Colors.transparent,
    backgroundColor: backgroundColor ?? Theme.of(context).cardColor,
    actions: actions ?? [],
  );
}

Widget _defaultBackButton(BuildContext context, GestureTapCallback? onTap) {
  return GestureDetector(
    onTap: onTap ?? () => Navigator.pop(context),
    child: Container(
      color: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: SizedBox(
          height: 10,
          width: 10,
          child: defaultImg(
            boxFit: BoxFit.contain,
            image: AppAssets.icArrowBackIcon,
            iconColor: context.colors.foregroundPrimary,
          ),
        ),
      ),
    ),
  );
}

class RoundBackButton extends StatelessWidget {
  const RoundBackButton({super.key, this.onTap});

  final GestureTapCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: InkWell(
        onTap: onTap ?? () => Navigator.pop(context),
        customBorder: const CircleBorder(),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: context.colors.surfaceSubtle,
            shape: BoxShape.circle,
          ),
          child: defaultImg(
            image: AppAssets.icArrowBackIcon,
            height: 24,
            width: 24,
            iconColor: context.colors.foregroundPrimary,
          ),
        ),
      ),
    );
  }
}

/// Height derives from width (square image + fixed info block); a fixed
/// childAspectRatio fits only one screen width. Shared with the shimmers.
SliverGridDelegate productGridDelegate(
  BuildContext context,
  double availableWidth, {
  int? columns,
  double spacing = 8,
  double mainAxisSpacing = 10,
  double? horizontalPadding,
}) {
  final int cols = columns ?? context.productGridColumns;
  final double padding = horizontalPadding ?? Constant.size10 * 2;
  final double cellWidth =
      (availableWidth - padding - (cols - 1) * spacing) / cols;
  return SliverGridDelegateWithFixedCrossAxisCount(
    mainAxisExtent: cellWidth + HomeScreenProductListItem.gridInfoHeight,
    crossAxisCount: cols,
    crossAxisSpacing: spacing,
    mainAxisSpacing: mainAxisSpacing,
  );
}

/// Pass the real grid's delegate in a constrained pane; the default count reads
/// the whole window and the skeleton's columns won't match.
Widget getProductListShimmer({
  required BuildContext context,
  required bool isGrid,
  SliverGridDelegate Function(BuildContext context, double width)? gridDelegate,
}) {
  return isGrid
      ? LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            return GridView.builder(
              itemCount: 6,
              padding: EdgeInsets.symmetric(
                horizontal: Constant.size10,
                vertical: Constant.size10,
              ),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemBuilder: (BuildContext context, int index) {
                return const CustomShimmer(
                  width: double.maxFinite,
                  height: double.maxFinite,
                );
              },
              gridDelegate:
                  gridDelegate?.call(context, constraints.maxWidth) ??
                  productGridDelegate(context, constraints.maxWidth),
            );
          },
        )
      : SingleChildScrollView(
          child: Column(
            mainAxisSize: .min,
            children: List.generate(20, (index) {
              return const Padding(
                padding: EdgeInsetsDirectional.fromSTEB(10, 0, 10, 10),
                child: CustomShimmer(width: double.maxFinite, height: 125),
              );
            }),
          ),
        );
}

Widget getProductItemShimmer({
  required BuildContext context,
  required bool isGrid,
}) {
  return isGrid
      ? LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            return GridView.builder(
              itemCount: 2,
              padding: EdgeInsets.symmetric(
                horizontal: Constant.size10,
                vertical: Constant.size10,
              ),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemBuilder: (BuildContext context, int index) {
                return const CustomShimmer(
                  width: double.maxFinite,
                  height: double.maxFinite,
                );
              },
              gridDelegate: productGridDelegate(context, constraints.maxWidth),
            );
          },
        )
      : const Padding(
          padding: EdgeInsetsDirectional.fromSTEB(10, 0, 10, 10),
          child: CustomShimmer(width: double.maxFinite, height: 125),
        );
}

Widget getSearchWidget({required BuildContext context}) {
  return GestureDetector(
    onTap: () {
      Navigator.pushNamed(context, productSearchScreen);
    },
    child: Container(
      color: Theme.of(context).cardColor,
      padding: const EdgeInsetsDirectional.only(start: 10, end: 10, bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: DesignConfig.boxDecoration(
                Theme.of(context).scaffoldBackgroundColor,
                10,
                isboarder: true,
                bordercolor: context.colors.foregroundTertiary.withValues(
                  alpha: 0.3,
                ),
                borderwidth: 1,
              ),
              child: Consumer<LanguageProvider>(
                builder: (context, provider, child) {
                  return ListTile(
                    dense: true,
                    title: TextField(
                      enabled: false,
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        hintText: getTranslatedValue(
                          context,
                          productSearchHintLabel,
                        ),
                        hintStyle: TextStyle(
                          color: context.colors.foregroundTertiary,
                        ),
                        iconColor: context.colors.foregroundTertiary,
                      ),
                    ),
                    horizontalTitleGap: 0,
                    contentPadding: EdgeInsets.zero,
                    leading: IconButton(
                      padding: EdgeInsets.zero,
                      icon: defaultImg(
                        image: AppAssets.searchIcon,
                        height: 20,
                        width: 20,
                        iconColor: context.colors.foregroundPrimary,
                      ),
                      onPressed: null,
                    ),
                    trailing: Padding(
                      padding: const EdgeInsetsDirectional.only(end: 10),
                      child: defaultImg(
                        image: AppAssets.voiceSearchIcon,
                        height: 24,
                        iconColor: context.colors.foregroundTertiary,
                        width: 24,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          SizedBox(width: Constant.size10),
          ChangeNotifierProvider<ProductDetailProvider>(
            create: (context) => ProductDetailProvider(),
            builder: (context, child) {
              return GestureDetector(
                onTap: () async {
                  await hasCameraPermissionGiven(context).then((value) async {
                    if (value.isGranted) {
                      Navigator.pushNamed(context, barCodeScanner).then((
                        value,
                      ) {
                        if (value != "-1" && value != null) {
                          Navigator.pushNamed(
                            context,
                            productListScreen,
                            // [from, id, title]. Listing, not detail:
                            // one barcode can match several sellers.
                            arguments: [
                              "barcode",
                              value.toString(),
                              value.toString(),
                            ],
                          );
                        }
                      });
                    } else if (value.isDenied) {
                      await Permission.camera.request();
                    } else if (value.isPermanentlyDenied) {
                      if (!Constant.session.getBoolData(
                        SessionManager.keyPermissionCameraHidePromptPermanently,
                      )) {
                        showModalBottomSheet(
                          context: context,
                          builder: (context) {
                            return Wrap(
                              children: [
                                PermissionHandlerBottomSheet(
                                  titleJsonKey: cameraPermissionTitleLabel,
                                  messageJsonKey: cameraPermissionMessageLabel,
                                  sessionKeyForAskNeverShowAgain: SessionManager
                                      .keyPermissionCameraHidePromptPermanently,
                                ),
                              ],
                            );
                          },
                        );
                      }
                    }
                  });
                },
                child: Container(
                  decoration: DesignConfig.boxDecoration(
                    context.colors.brandBackgroundDefault,
                    10,
                  ),
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  child: defaultImg(
                    image: AppAssets.barcodeScannerIcon,
                    iconColor: Colors.white,
                    height: 24,
                    width: 24,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    ),
  );
}

Widget setRefreshIndicator({
  required RefreshCallback refreshCallback,
  required Widget child,
}) {
  return RefreshIndicator(
    onRefresh: refreshCallback,
    child: child,
    backgroundColor: Colors.transparent,
    color: navigatorKey.currentContext?.colors.brandBackgroundDefault ??
        Colors.white,
    triggerMode: RefreshIndicatorTriggerMode.anywhere,
  );
}

Widget setNotificationIcon({required BuildContext context}) {
  return IconButton(
    onPressed: () {
      Navigator.pushNamed(context, notificationListScreen);
    },
    icon: defaultImg(
      image: AppAssets.notificationIcon,
      iconColor: context.colors.brandBackgroundDefault,
    ),
  );
}

Widget getOverallRatingSummary({
  required BuildContext context,
  required ProductRatingData productRatingData,
  required String totalRatings,
}) {
  int fiveStarCount = productRatingData.fiveStarRating.toString().toInt;
  int fourStarCount = productRatingData.fourStarRating.toString().toInt;
  int threeStarCount = productRatingData.threeStarRating.toString().toInt;
  int twoStarCount = productRatingData.twoStarRating.toString().toInt;
  int oneStarCount = productRatingData.oneStarRating.toString().toInt;
  int totalCount = totalRatings.toString().toInt;

  double fiveStarPercentage = totalCount > 0 ? fiveStarCount / totalCount : 0.0;
  double fourStarPercentage = totalCount > 0 ? fourStarCount / totalCount : 0.0;
  double threeStarPercentage = totalCount > 0
      ? threeStarCount / totalCount
      : 0.0;
  double twoStarPercentage = totalCount > 0 ? twoStarCount / totalCount : 0.0;
  double oneStarPercentage = totalCount > 0 ? oneStarCount / totalCount : 0.0;

  return Row(
    children: [
      Column(
        children: [
          CircleAvatar(
            backgroundColor: context.colors.brandBackgroundDefault,
            maxRadius: 45,
            minRadius: 20,
            child: CustomTextLabel(
              text:
                  "${totalRatings}", //"${productRatingData.averageRating.toString().toDouble}",
              style: AppTypography.displaySmall.copyWith(color: Colors.white),
            ),
          ),
          getSizedBox(height: 10),
          CustomTextLabel(
            text: "${getTranslatedValue(context, ratingLabel)}\n$totalCount",
            style: TextStyle(color: context.colors.foregroundTertiary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
      Container(
        margin: EdgeInsetsDirectional.only(start: 20, end: 20),
        color: context.colors.foregroundTertiary,
        height: 165,
        width: 0.7,
      ),
      Expanded(
        child: Column(
          children: [
            PercentageWiseRatingBar(
              context: context,
              index: 4,
              totalRatings: fiveStarCount,
              ratingPercentage: fiveStarPercentage,
            ),
            PercentageWiseRatingBar(
              context: context,
              index: 3,
              totalRatings: fourStarCount,
              ratingPercentage: fourStarPercentage,
            ),
            PercentageWiseRatingBar(
              context: context,
              index: 2,
              totalRatings: threeStarCount,
              ratingPercentage: threeStarPercentage,
            ),
            PercentageWiseRatingBar(
              context: context,
              index: 1,
              totalRatings: twoStarCount,
              ratingPercentage: twoStarPercentage,
            ),
            PercentageWiseRatingBar(
              context: context,
              index: 0,
              totalRatings: oneStarCount,
              ratingPercentage: oneStarPercentage,
            ),
          ],
        ),
      ),
    ],
  );
}

Widget PercentageWiseRatingBar({
  required double ratingPercentage,
  required int totalRatings,
  required int index,
  required BuildContext context,
}) {
  return Column(
    children: [
      Row(
        children: [
          CustomTextLabel(text: "${index + 1}"),
          getSizedBox(width: 5),
          Icon(Icons.star_rounded, color: Colors.amber),
          getSizedBox(width: 5),
          Expanded(
            child: Container(
              height: 5,
              decoration: BoxDecoration(
                color: context.colors.foregroundPrimary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(7),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  double fillWidth = 0.0;

                  if (totalRatings > 0) {
                    // Width by star level, not count: 60% to 100%.
                    double starLevelPercentage =
                        0.6 + ((index) * 0.1);
                    fillWidth = constraints.maxWidth * starLevelPercentage;
                  } else {
                    fillWidth = 0.0;
                  }

                  if (fillWidth <= 0) {
                    return SizedBox.shrink();
                  }

                  return Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Container(
                      width: fillWidth,
                      height: 5,
                      decoration: BoxDecoration(
                        color: context.colors.brandBackgroundDefault,
                        borderRadius: BorderRadius.circular(7),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          getSizedBox(width: 10),
          CustomTextLabel(
            text: "$totalRatings",
            style: AppTypography.titleSmall.copyWith(
              color: context.colors.foregroundTertiary,
            ),
          ),
        ],
      ),
      getSizedBox(height: 10),
    ],
  );
}

double calculatePercentage({
  required int totalRatings,
  required int starsWiseRatings,
}) {
  if (totalRatings == 0) {
    return 0.0;
  }

  double percentage = (starsWiseRatings * 100) / totalRatings;
  double result = percentage / 100;
  debugPrint(
    "calculatePercentage: starsWise=$starsWiseRatings, total=$totalRatings, percentage=$percentage%, result=$result",
  );
  return result;
}

Widget getRatingReviewItem({
  required BuildContext context,
  required ProductRatingList rating,
  bool showImages = true,
}) {
  final List<ProductRatingImages> images =
      rating.images ?? const <ProductRatingImages>[];

  return Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: context.colors.surfaceDefault,
      border: Border.all(color: context.colors.borderSubtle),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Row(
          spacing: 10,
          children: [
            ReviewScoreBadge(rate: rating.rate.toString()),
            Expanded(
              child: CustomTextLabel(
                text: rating.user?.name.toString() ?? "",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelLarge.copyWith(
                  color: context.colors.foregroundPrimary,
                ),
              ),
            ),
            CustomTextLabel(
              text: rating.updatedAt.toString().timeAgo(context),
              maxLines: 1,
              style: AppTypography.labelMedium.copyWith(
                color: context.colors.foregroundSecondary,
              ),
            ),
          ],
        ),
        // Collapsed so a long review can't stretch the fixed-height carousel.
        if (rating.review.toString().length > 100)
          ExpandableText(
            text: rating.review.toString(),
            max: 0.2,
            color: context.colors.foregroundPrimary,
          )
        else
          CustomTextLabel(
            text: rating.review.toString(),
            softWrap: true,
            style: AppTypography.bodyMedium.copyWith(
              color: context.colors.foregroundPrimary,
            ),
          ),
        if (showImages && images.isNotEmpty)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: List.generate(images.length, (index) {
              return GestureDetector(
                onTap: () {
                  Navigator.pushNamed(
                    context,
                    fullScreenProductImageScreen,
                    arguments: [
                      index,
                      images.map((e) => e.imageUrl.toString()).toList(),
                    ],
                  );
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  clipBehavior: Clip.antiAliasWithSaveLayer,
                  child: setNetworkImg(
                    image: images[index].imageUrl ?? "",
                    width: 50,
                    height: 50,
                    boxFit: BoxFit.cover,
                  ),
                ),
              );
            }),
          ),
      ],
    ),
  );
}

Widget CheckoutShimmer() {
  return Column(
    crossAxisAlignment: .start,
    mainAxisAlignment: .start,
    children: [
      CustomShimmer(
        margin: EdgeInsetsDirectional.all(Constant.size10),
        borderRadius: 7,
        width: double.maxFinite,
        height: 150,
      ),
      const CustomShimmer(
        width: 250,
        height: 25,
        borderRadius: 10,
        margin: EdgeInsetsDirectional.all(10),
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: List.generate(10, (index) {
            return const CustomShimmer(
              width: 50,
              height: 80,
              borderRadius: 10,
              margin: EdgeInsetsDirectional.fromSTEB(10, 0, 0, 10),
            );
          }),
        ),
      ),
      const CustomShimmer(
        width: double.maxFinite,
        height: 45,
        borderRadius: 10,
        margin: EdgeInsetsDirectional.all(10),
      ),
      const CustomShimmer(
        width: double.maxFinite,
        height: 45,
        borderRadius: 10,
        margin: EdgeInsetsDirectional.all(10),
      ),
      const CustomShimmer(
        width: 250,
        height: 25,
        borderRadius: 10,
        margin: EdgeInsetsDirectional.all(10),
      ),
      const CustomShimmer(
        width: double.maxFinite,
        height: 45,
        borderRadius: 10,
        margin: EdgeInsetsDirectional.all(10),
      ),
      const CustomShimmer(
        width: double.maxFinite,
        height: 45,
        borderRadius: 10,
        margin: EdgeInsetsDirectional.all(10),
      ),
      const CustomShimmer(
        width: double.maxFinite,
        height: 45,
        borderRadius: 10,
        margin: EdgeInsetsDirectional.all(10),
      ),
    ],
  );
}

Widget DeliveryChargeShimmer() {
  return Padding(
    padding: EdgeInsets.all(Constant.size10),
    child: Column(
      children: [
        Row(
          mainAxisAlignment: .spaceBetween,
          children: [
            const Expanded(child: CustomShimmer(height: 20, borderRadius: 7)),
            getSizedBox(width: Constant.size10),
            const Expanded(
              child: CustomShimmer(height: 20, width: 80, borderRadius: 7),
            ),
          ],
        ),
        getSizedBox(height: Constant.size7),
        Row(
          mainAxisAlignment: .spaceBetween,
          children: [
            const Expanded(child: CustomShimmer(height: 20, borderRadius: 7)),
            getSizedBox(width: Constant.size10),
            const Expanded(child: CustomShimmer(height: 20, borderRadius: 7)),
          ],
        ),
        getSizedBox(height: Constant.size7),
        Row(
          mainAxisAlignment: .spaceBetween,
          children: [
            const Expanded(child: CustomShimmer(height: 22, borderRadius: 7)),
            getSizedBox(width: Constant.size10),
            const Expanded(child: CustomShimmer(height: 22, borderRadius: 7)),
          ],
        ),
        getSizedBox(height: Constant.size7),
      ],
    ),
  );
}

class DashedDivider extends StatelessWidget {
  const DashedDivider({
    super.key,
    this.color,
    this.height = 1,
    this.dashWidth = 5,
    this.dashGap = 5,
  });

  final Color? color;

  /// Stroke thickness; also the widget's height.
  final double height;

  final double dashWidth;
  final double dashGap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: CustomPaint(
        painter: _DashedLinePainter(
          color: color ?? context.colors.foregroundTertiary,
          thickness: height,
          dashWidth: dashWidth,
          dashGap: dashGap,
        ),
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter({
    required this.color,
    required this.thickness,
    required this.dashWidth,
    required this.dashGap,
  });

  final Color color;
  final double thickness;
  final double dashWidth;
  final double dashGap;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = thickness;

    final double y = size.height / 2;
    for (double x = 0; x < size.width; x += dashWidth + dashGap) {
      canvas.drawLine(
        Offset(x, y),
        Offset((x + dashWidth).clamp(0.0, size.width), y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedLinePainter old) =>
      old.color != color ||
      old.thickness != thickness ||
      old.dashWidth != dashWidth ||
      old.dashGap != dashGap;
}

Widget getHomeScreenShimmer(BuildContext context) {
  return Padding(
    padding: EdgeInsets.symmetric(
      vertical: Constant.size10,
      horizontal: Constant.size10,
    ),
    child: Column(
      children: [
        CustomShimmer(height: context.height * 0.26, width: context.width),
        getSizedBox(height: Constant.size10),
        CustomShimmer(height: Constant.size10, width: context.width),
        getSizedBox(height: Constant.size10),
        getCategoryShimmer(
          context: context,
          count: 6,
          padding: EdgeInsets.zero,
        ),
        getSizedBox(height: Constant.size10),
        Column(
          children: List.generate(5, (index) {
            return Column(
              children: [
                const CustomShimmer(height: 50),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(5, (index) {
                      return Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: Constant.size10,
                          horizontal: Constant.size5,
                        ),
                        child: CustomShimmer(
                          height: 210,
                          width: context.width * 0.4,
                        ),
                      );
                    }),
                  ),
                ),
              ],
            );
          }),
        ),
      ],
    ),
  );
}

Widget ProductListViewListingWidget({
  required List<ProductListItem> products,
  String? heroTagPrefix,
}) {
  return Column(
    mainAxisSize: .min,
    children: [
      getSizedBox(height: Constant.size10),
      ...List.generate(products.length, (index) {
        return Column(
          mainAxisSize: .min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ProductCardMedium(
                product: products[index],
                position: index,
                heroTagPrefix: heroTagPrefix,
              ),
            ),
            if (index != products.length - 1) ...[
              getSizedBox(height: 8),
              Container(
                height: 1,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                color: navigatorKey.currentContext!.colors.borderDefault,
              ),
              getSizedBox(height: 8),
            ],
          ],
        );
      }),
    ],
  );
}

Widget ProductGridViewListingWidget({
  required BuildContext context,
  required List<ProductListItem> products,
  String? heroTagPrefix,
}) {
  return LayoutBuilder(
    builder: (BuildContext context, BoxConstraints constraints) {
      return GridView.builder(
        itemCount: products.length,
        padding: EdgeInsetsDirectional.only(
          start: Constant.size10,
          end: Constant.size10,
          bottom: Constant.size10,
          top: Constant.size5,
        ),
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemBuilder: (BuildContext context, int index) {
          return HomeScreenProductListItem(
            product: products[index],
            position: index,
            isGrid: true,
            heroTagPrefix: heroTagPrefix,
          );
        },
        gridDelegate: productGridDelegate(context, constraints.maxWidth),
      );
    },
  );
}

Widget ProductWidget({
  VoidCallback? voidCallBack,
  required String from,
  String? heroTagPrefix,
}) {
  return Consumer<ProductListProvider>(
    builder: (context, productListProvider, _) {
      List<ProductListItem> products = productListProvider.products;
      if (productListProvider.productState == ProductState.initial ||
          productListProvider.productState == ProductState.loading) {
        return getProductListShimmer(
          context: context,
          isGrid: context
              .read<ProductChangeListingTypeProvider>()
              .getListingType(),
        );
      } else if (productListProvider.productState == ProductState.loaded ||
          productListProvider.productState == ProductState.loadingMore) {
        return Column(
          children: [
            (context
                            .read<ProductChangeListingTypeProvider>()
                            .getListingType() ==
                        true &&
                    from == "product_listing")
                ? /* GRID VIEW UI */ ProductGridViewListingWidget(
                    context: context,
                    products: products,
                    heroTagPrefix: heroTagPrefix,
                  )
                : /* LIST VIEW UI */ ProductListViewListingWidget(
                    products: products,
                    heroTagPrefix: heroTagPrefix,
                  ),
            if (productListProvider.productState == ProductState.loadingMore)
              getProductItemShimmer(
                context: context,
                isGrid: context
                    .read<ProductChangeListingTypeProvider>()
                    .getListingType(),
              ),
            if (context.watch<CartProvider>().totalItemsCount > 0)
              getSizedBox(height: 65),
          ],
        );
      } else if (productListProvider.productState == ProductState.empty &&
          from == "product_listing") {
        return DefaultBlankItemMessageScreen(
          // Parent SingleChildScrollView owns scrolling and pull-to-refresh.
          scrollable: false,
          title: emptyProductListMessageLabel,
          description: emptyProductListDescriptionLabel,
          image: AppAssets.noProductIcon,
        );
      } else if (from != "product_listing") {
        return Container();
      } else {
        return NoInternetConnectionScreen(
          scrollable: false,
          height: context.height * 0.65,
          message: productListProvider.message,
          callback: voidCallBack,
        );
      }
    },
  );
}

const double _otpGap = 12;

PinTheme _otpBoxTheme(
  BuildContext context, {
  required double width,
  required Color fill,
  required Color border,
  required double borderWidth,
  required Color textColor,
}) {
  return PinTheme(
    width: width,
    height: width,
    textStyle: AppTypography.titleSmall.copyWith(color: textColor),
    decoration: BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(FieldTokens.radius),
      border: Border.all(color: border, width: borderWidth),
    ),
  );
}

Widget otpPinWidget({
  required BuildContext context,
  required TextEditingController pinController,
  VoidCallback? onCompleted,
}) {
  return LayoutBuilder(
    builder: (context, constraints) {
      final double boxWidth = (constraints.maxWidth - _otpGap * 5) / 6;

      final PinTheme defaultTheme = _otpBoxTheme(
        context,
        width: boxWidth,
        fill: FieldTokens.idleFill(context),
        border: FieldTokens.idleBorder(context),
        borderWidth: FieldTokens.idleBorderWidth,
        textColor: context.colors.foregroundTertiary,
      );

      return Directionality(
        textDirection: TextDirection.ltr,
        child: Pinput(
          defaultPinTheme: defaultTheme,
          focusedPinTheme: _otpBoxTheme(
            context,
            width: boxWidth,
            fill: FieldTokens.focusFill(context),
            border: FieldTokens.focusBorder(context),
            borderWidth: FieldTokens.focusBorderWidth,
            textColor: context.colors.foregroundPrimary,
          ),
          submittedPinTheme: _otpBoxTheme(
            context,
            width: boxWidth,
            fill: FieldTokens.focusFill(context),
            border: FieldTokens.filledBorder(context),
            borderWidth: FieldTokens.idleBorderWidth,
            textColor: context.colors.foregroundPrimary,
          ),
          controller: pinController,
          length: 6,
          separatorBuilder: (index) => const SizedBox(width: _otpGap),
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          hapticFeedbackType: HapticFeedbackType.heavyImpact,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            FilteringTextInputFormatter.singleLineFormatter,
          ],
          autofocus: true,
          closeKeyboardWhenCompleted: true,
          pinAnimationType: PinAnimationType.fade,
          pinputAutovalidateMode: PinputAutovalidateMode.onSubmit,
          enableSuggestions: true,
          pinContentAlignment: AlignmentDirectional.center,
          isCursorAnimationEnabled: true,
          onCompleted: (value) {
            onCompleted?.call();
          },
        ),
      );
    },
  );
}
