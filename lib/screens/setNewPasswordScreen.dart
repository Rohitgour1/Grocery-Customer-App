import 'package:project/helper/utils/generalImports.dart';

/// Figma node 1221:6868 — final step of the forgot-password flow. Collects the
/// new password + confirmation and calls [forgotPasswordApi]. Reached after the
/// OTP is verified on [ForgotOtpVerificationScreen], which passes the verified
/// identity forward (email + otp, or mobile + country code for phone).
// ignore: must_be_immutable
class SetNewPasswordScreen extends StatefulWidget {
  /// "email" or "phone" — drives which params the reset call sends.
  final String type;

  // Email flow.
  final String? email;
  final String? otp;

  // Phone flow (firebase sign-in already happened on the verification screen).
  final String? mobile;
  final CountryCode? countryCode;
  final String? otpVerifyMethod;

  const SetNewPasswordScreen({
    Key? key,
    required this.type,
    this.email,
    this.otp,
    this.mobile,
    this.countryCode,
    this.otpVerifyMethod,
  }) : super(key: key);

  @override
  State<SetNewPasswordScreen> createState() => _SetNewPasswordScreenState();
}

class _SetNewPasswordScreenState extends State<SetNewPasswordScreen> {
  final TextEditingController editPasswordTextEditingController =
      TextEditingController();
  final TextEditingController editConfirmPasswordTextEditingController =
      TextEditingController();
  bool isLoading = false;

  @override
  void dispose() {
    editPasswordTextEditingController.dispose();
    editConfirmPasswordTextEditingController.dispose();
    super.dispose();
  }

  bool get _canProceed =>
      editPasswordTextEditingController.text.isNotEmpty &&
      editConfirmPasswordTextEditingController.text.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.backgroundSubtle,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: backButton(),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CustomTextLabel(
                    jsonKey: setNewPasswordTitleLabel,
                    style: AppTypography.headlineMedium.copyWith(
                      color: context.colors.foregroundPrimary,
                    ),
                  ),
                  getSizedBox(height: 4),
                  CustomTextLabel(
                    jsonKey: setNewPasswordSubtitleLabel,
                    style: AppTypography.bodyMedium.copyWith(
                      color: context.colors.foregroundSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: formContainer()),
          ],
        ),
      ),
    );
  }

  // Figma 63:1098 — opaque white pill, 12 padding, 24px arrow icon.
  Widget backButton() {
    return GestureDetector(
      onTap: () => Navigator.pop(context),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: context.colors.surfaceDefault,
          shape: BoxShape.circle,
        ),
        child: SizedBox(
          width: 24,
          height: 24,
          child: defaultImg(
            boxFit: BoxFit.contain,
            image: AppAssets.icArrowBackIcon,
            iconColor: context.colors.foregroundPrimary,
          ),
        ),
      ),
    );
  }

  Widget formContainer() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.surfaceDefault,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsetsDirectional.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            passwordField(
              controller: editPasswordTextEditingController,
              hintKey: createPasswordHintLabel,
              errorKey: enterValidPasswordLabel,
              textInputAction: TextInputAction.next,
            ),
            getSizedBox(height: 12),
            passwordField(
              controller: editConfirmPasswordTextEditingController,
              hintKey: confirmPasswordLabel,
              errorKey: enterValidConfirmPasswordLabel,
              textInputAction: TextInputAction.done,
            ),
            getSizedBox(height: 16),
            submitBtn(),
          ],
        ),
      ),
    );
  }

  Widget passwordField({
    required TextEditingController controller,
    required String hintKey,
    required String errorKey,
    required TextInputAction textInputAction,
  }) {
    return ChangeNotifierProvider<PasswordShowHideProvider>(
      create: (context) => PasswordShowHideProvider(),
      child: Consumer<PasswordShowHideProvider>(
        builder: (context, provider, child) {
          return premiumTextFieldWidget(
            context,
            controller: controller,
            hint: getTranslatedValue(context, hintKey),
            errorLabel: getTranslatedValue(context, errorKey),
            validation: (value) => emptyValidation(value),
            keyboardType: TextInputType.text,
            prefixWidget: defaultImg(
              image: AppAssets.lockIcon,
              width: 20,
              height: 20,
              iconColor: context.colors.foregroundTertiary,
            ),
            obscureText: provider.isPasswordShowing(),
            textInputAction: textInputAction,
            autofillHints: const [AutofillHints.newPassword],
            suffixIcon: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => provider.togglePasswordVisibility(),
              child: defaultImg(
                image: provider.isPasswordShowing()
                    ? AppAssets.hidePasswordIcon
                    : AppAssets.showPasswordIcon,
                iconColor: context.colors.foregroundTertiary,
                width: 14,
                height: 14,
                padding: EdgeInsetsDirectional.all(16),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget submitBtn() {
    return isLoading
        ? Container(
            height: 52,
            alignment: AlignmentDirectional.center,
            child: const CircularProgressIndicator(),
          )
        : ListenableBuilder(
            listenable: Listenable.merge([
              editPasswordTextEditingController,
              editConfirmPasswordTextEditingController,
            ]),
            builder: (context, _) => darkBtnWidget(
              context,
              width: double.infinity,
              height: 52,
              borderRadius: 16,
              enabled: _canProceed,
              title: getTranslatedValue(context, submitSecurelyLabel),
              callback: resetPassword,
            ),
          );
  }

  Future<void> resetPassword() async {
    if (!await _validate()) return;
    setState(() => isLoading = true);

    final Map<String, dynamic> params = widget.type == "phone"
        ? {
            ApiAndParams.mobile: widget.mobile,
            ApiAndParams.countryCode: widget.countryCode?.dialCode,
            ApiAndParams.password: editPasswordTextEditingController.text,
            ApiAndParams.passwordConfirmation:
                editConfirmPasswordTextEditingController.text,
            ApiAndParams.type: "phone",
            ApiAndParams.otpVerifyMethod: widget.otpVerifyMethod ?? "firebase",
          }
        : {
            ApiAndParams.email: widget.email,
            ApiAndParams.otp: widget.otp,
            ApiAndParams.password: editPasswordTextEditingController.text,
            ApiAndParams.passwordConfirmation:
                editConfirmPasswordTextEditingController.text,
            ApiAndParams.type: "email",
          };

    await forgotPasswordApi(context: context, params: params).then((value) {
      if (!mounted) return;
      setState(() => isLoading = false);
      final bool ok = value[ApiAndParams.status].toString() == "1";
      showMessage(
        context,
        getTranslatedValue(context, value[ApiAndParams.message].toString()),
        ok ? MessageType.success : MessageType.warning,
      );
      if (ok) {
        // Reset done → drop the whole flow, back to login to sign in fresh.
        Navigator.of(
          context,
        ).popUntil((route) => route.settings.name == loginAccountScreen);
      }
    });
  }

  Future<bool> _validate() async {
    if (!await checkInternetConnection()) {
      showMessage(
        context,
        getTranslatedValue(context, checkInternetLabel),
        MessageType.warning,
      );
      return false;
    }
    if (editPasswordTextEditingController.text.length <= 5) {
      showMessage(
        context,
        getTranslatedValue(context, passwordTooShortLabel),
        MessageType.warning,
      );
      return false;
    }
    if (editPasswordTextEditingController.text !=
        editConfirmPasswordTextEditingController.text) {
      showMessage(
        context,
        getTranslatedValue(context, passwordConfirmMismatchLabel),
        MessageType.warning,
      );
      return false;
    }
    return true;
  }
}
