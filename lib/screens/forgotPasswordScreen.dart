import 'package:flutter/cupertino.dart';
import 'package:project/helper/utils/generalImports.dart';
import 'package:project/helper/utils/keyboardOverlay.dart';
import 'package:project/screens/forgotOtpVerificationScreen.dart';

/// Figma node 1221:6657 — request step of the forgot-password flow. Collects
/// the account identity (email or mobile), sends an OTP, then pushes
/// [ForgotOtpVerificationScreen]. Password entry lives on the later
/// [SetNewPasswordScreen]; the flow is one screen per Figma frame.
// ignore: must_be_immutable
class ForgotPasswordScreen extends StatefulWidget {
  bool? showMobileNumberWidget;
  String? from;
  ForgotPasswordScreen({Key? key, this.showMobileNumberWidget, this.from})
    : super(key: key);

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordState();
}

class _ForgotPasswordState extends State<ForgotPasswordScreen> {
  CountryCode? selectedCountryCode;
  final TextEditingController editEmailTextEditingController =
      TextEditingController();
  final TextEditingController editMobileTextEditingController =
      TextEditingController();
  bool isLoading = false;
  final FirebaseAuth firebaseAuth = FirebaseAuth.instance;
  int? forceResendingToken;

  FocusNode focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    focusNode.addListener(() {
      bool hasFocus = focusNode.hasFocus;
      if (hasFocus) {
        KeyboardOverlay.showOverlay(context);
      } else {
        KeyboardOverlay.removeOverlay();
      }
    });
  }

  @override
  void dispose() {
    editEmailTextEditingController.dispose();
    editMobileTextEditingController.dispose();
    focusNode.dispose();
    super.dispose();
  }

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
            // Top App Bar — 16h/8v padding, circular white back button.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: backButtonText(),
            ),
            // Title + subtitle block — 16 padding, 4 gap.
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CustomTextLabel(
                    jsonKey: forgotPasswordTitleLabel,
                    style: AppTypography.headlineMedium.copyWith(
                      color: context.colors.foregroundPrimary,
                    ),
                  ),
                  getSizedBox(height: 4),
                  CustomTextLabel(
                    jsonKey: widget.showMobileNumberWidget == true
                        ? forgotPasswordSubtitlePhoneLabel
                        : forgotPasswordSubtitleLabel,
                    style: AppTypography.bodyMedium.copyWith(
                      color: context.colors.foregroundSecondary,
                    ),
                  ),
                ],
              ),
            ),
            // Form container fills the remaining height to the screen bottom.
            Expanded(child: loginWidgets()),
          ],
        ),
      ),
    );
  }

  // Figma 63:1098 — opaque white pill, 12 padding, 24px arrow icon.
  Widget backButtonText() {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
      },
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

  // Push the verification step with the identity the OTP was sent to.
  void _goToVerification({
    required String type,
    String? email,
    String? otpVerificationId,
    String? otpVerifyMethod,
  }) {
    if (!mounted) return;
    setState(() => isLoading = false);
    Navigator.of(context).push(
      CupertinoPageRoute(
        builder: (_) => ForgotOtpVerificationScreen(
          type: type,
          email: email,
          mobile: type == "phone" ? editMobileTextEditingController.text : null,
          countryCode: type == "phone" ? selectedCountryCode : null,
          otpVerificationId: otpVerificationId,
          otpVerifyMethod: otpVerifyMethod,
        ),
      ),
    );
  }

  // Phone: send the OTP (firebase or custom SMS gateway) → verification screen.
  firebaseLoginProcess() async {
    if (editMobileTextEditingController.text.isEmpty ||
        selectedCountryCode == null) {
      return;
    }
    if (context
            .read<AppSettingsProvider>()
            .settingsData!
            .firebaseAuthentication ==
        "1") {
      await firebaseAuth.verifyPhoneNumber(
        timeout: const Duration(minutes: 1, seconds: 30),
        phoneNumber:
            '${selectedCountryCode!.dialCode}${editMobileTextEditingController.text}',
        verificationCompleted: (PhoneAuthCredential credential) {},
        verificationFailed: (FirebaseAuthException e) {
          if (!mounted) return;
          if (e.message != null &&
              (e.message!.contains("TOO_LONG") ||
                  e.message!.contains("TOO_SHORT"))) {
            showMessage(
              context,
              getTranslatedValue(
                context,
                firebaseInvalidMobileNumberMessageLabel,
              ),
              MessageType.warning,
            );
          } else {
            showMessage(context, e.message ?? "", MessageType.warning);
          }
          setState(() => isLoading = false);
        },
        codeSent: (String verificationId, int? resendToken) {
          forceResendingToken = resendToken;
          _goToVerification(
            type: "phone",
            otpVerificationId: verificationId,
            otpVerifyMethod: "firebase",
          );
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          if (mounted) setState(() => isLoading = false);
        },
        forceResendingToken: forceResendingToken,
      );
    } else if (Constant.customSmsGatewayOtpBased == "1") {
      context
          .read<UserProfileProvider>()
          .sendCustomOTPSmsProvider(
            context: context,
            params: {
              ApiAndParams.phone:
                  "${selectedCountryCode!.dialCode}${editMobileTextEditingController.text}",
            },
          )
          .then((value) {
            if (!mounted) return;
            if (value == "1") {
              _goToVerification(type: "phone", otpVerifyMethod: "twilio");
            } else {
              setState(() => isLoading = false);
              showMessage(
                context,
                getTranslatedValue(context, smsGatewayErrorLabel),
                MessageType.warning,
              );
            }
          });
    }
  }

  // Enable the button as soon as the request field has a value.
  bool get _canProceed => widget.showMobileNumberWidget == true
      ? editMobileTextEditingController.text.trim().isNotEmpty
      : editEmailTextEditingController.text.trim().isNotEmpty;

  Widget proceedBtn() {
    return (isLoading)
        ? Container(
            height: 52,
            alignment: AlignmentDirectional.center,
            child: const CircularProgressIndicator(),
          )
        : ListenableBuilder(
            listenable: Listenable.merge([
              editMobileTextEditingController,
              editEmailTextEditingController,
            ]),
            // The builder's own context must not be bound here. Flipping
            // `isLoading` swaps this whole ListenableBuilder for the spinner
            // above, so by the time an async callback below resolves, that
            // element is deactivated and any Provider lookup through it throws.
            // Leaving the parameter unnamed keeps `context` resolving to the
            // State's, which survives the swap.
            builder: (_, __) => darkBtnWidget(
              context,
              width: double.infinity,
              height: 52,
              borderRadius: 16,
              enabled: _canProceed,
              title: getTranslatedValue(context, submitSecurelyLabel),
              callback: () async {
                if (await fieldValidation() != true) return;
                if (!mounted) return;
                setState(() => isLoading = true);
                if (widget.showMobileNumberWidget == true) {
                  // Phone: confirm the account exists, then send the OTP.
                  await context
                      .read<UserProfileProvider>()
                      .verifyUserExistProvider(
                        context: context,
                        params: {
                          ApiAndParams.type: "phone",
                          ApiAndParams.mobile:
                              editMobileTextEditingController.text,
                          ApiAndParams.countryCode: selectedCountryCode!
                              .dialCode
                              .toString(),
                        },
                      )
                      .then((value) {
                        if (!mounted) return;
                        if (value[ApiAndParams.status].toString() == "1" &&
                            value[ApiAndParams.message] ==
                                "user_already_exist") {
                          firebaseLoginProcess();
                        } else {
                          showMessage(
                            context,
                            getTranslatedValue(
                              context,
                              value[ApiAndParams.message].toString(),
                            ),
                            MessageType.warning,
                          );
                          setState(() => isLoading = false);
                        }
                      });
                } else {
                  // Email: send the OTP to the address.
                  sendOTPForgotPasswordApi(
                    params: {
                      ApiAndParams.email: editEmailTextEditingController.text,
                    },
                    context: context,
                  ).then((value) {
                    if (!mounted) return;
                    if (value[ApiAndParams.status].toString() == "1") {
                      showMessage(
                        context,
                        getTranslatedValue(
                          context,
                          value[ApiAndParams.message].toString(),
                        ),
                        MessageType.success,
                      );
                      _goToVerification(
                        type: "email",
                        email: editEmailTextEditingController.text,
                      );
                    } else {
                      showMessage(
                        context,
                        getTranslatedValue(
                          context,
                          value[ApiAndParams.message].toString(),
                        ),
                        MessageType.warning,
                      );
                      setState(() => isLoading = false);
                    }
                  });
                }
              },
            ),
          );
  }

  // Figma form container — white surface, rounded top 28, 16 padding, 16 gap.
  // Scrolls so the keyboard never clips the fields.
  Widget loginWidgets() {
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
          crossAxisAlignment: .start,
          mainAxisSize: .min,
          children: [
            Visibility(
              visible:
                  widget.showMobileNumberWidget == true &&
                  widget.from == "user_exist_password_blank",
              child: Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  getTranslatedValue(context, systemUpgradeMessageLabel),
                  style: AppTypography.bodySmall.copyWith(
                    color: context.colors.statusErrorDefault,
                  ),
                ),
              ),
            ),
            widget.showMobileNumberWidget! ? mobileWidget() : emailWidget(),
            getSizedBox(height: 16),
            proceedBtn(),
          ],
        ),
      ),
    );
  }

  Widget emailWidget() {
    return premiumTextFieldWidget(
      context,
      controller: editEmailTextEditingController,
      hint: getTranslatedValue(context, emailAddressHintLabel),
      errorLabel: getTranslatedValue(context, enterValidEmailLabel),
      validation: (value) => emailValidation(value),
      keyboardType: TextInputType.emailAddress,
      prefixWidget: defaultImg(
        image: AppAssets.emailOutlineIcon,
        width: 20,
        height: 20,
        iconColor: context.colors.foregroundTertiary,
      ),
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.email],
    );
  }

  Widget mobileWidget() {
    return premiumPhoneInputField(
      context,
      controller: editMobileTextEditingController,
      hintText: getTranslatedValue(context, phoneNumberHintLabel),
      onCountryChanged: (code) => selectedCountryCode = code,
      focusNode: Platform.isIOS ? focusNode : null,
      isLoading: isLoading,
    );
  }

  Future<bool> fieldValidation() async {
    if (!await checkInternetConnection()) {
      if (!mounted) return false;
      showMessage(
        context,
        getTranslatedValue(context, checkInternetLabel),
        MessageType.warning,
      );
      return false;
    }
    final String? inputValidation = widget.showMobileNumberWidget == true
        ? await phoneValidation(editMobileTextEditingController.text)
        : await emailValidation(editEmailTextEditingController.text);
    if (inputValidation == "") {
      if (!mounted) return false;
      showMessage(
        context,
        getTranslatedValue(
          context,
          widget.showMobileNumberWidget == true
              ? enterValidMobileLabel
              : enterValidEmailLabel,
        ),
        MessageType.warning,
      );
      return false;
    }
    return true;
  }
}
