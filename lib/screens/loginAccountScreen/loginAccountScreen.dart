import 'package:google_sign_in/google_sign_in.dart';
import 'package:project/helper/utils/generalImports.dart';
import 'package:project/helper/utils/keyboardOverlay.dart';

enum AuthProviders { phone, google, apple, emailPassword }

class LoginAccountScreen extends StatefulWidget {
  final String? from;

  const LoginAccountScreen({Key? key, this.from}) : super(key: key);

  @override
  State<LoginAccountScreen> createState() => _LoginAccountState();
}

class _LoginAccountState extends State<LoginAccountScreen> {
  CountryCode? selectedCountryCode;

  // TODO REMOVE DEMO NUMBER FROM HERE
  TextEditingController editMobileTextEditingController = TextEditingController(
    text: "9876543210",
  );
  final TextEditingController editEmailTextEditingController =
      TextEditingController();
  final TextEditingController editPasswordTextEditingController =
      TextEditingController();
  final TextEditingController editPhonePasswordTextEditingController =
      TextEditingController();
  final pinController = TextEditingController();
  String otpVerificationId = "";
  int? forceResendingToken;
  bool showMobileNumberWidget = Constant.authTypePhoneLogin == "1",
      showOtpWidget = false,
      isLoading = false;

  final FirebaseAuth firebaseAuth = FirebaseAuth.instance;
  GoogleSignIn googleSignIn = GoogleSignIn.instance;

  AuthProviders authProvider = Constant.authTypePhoneLogin == "1"
      ? AuthProviders.phone
      : Constant.authTypeEmailLogin == "1"
      ? AuthProviders.emailPassword
      : Constant.authTypeGoogleLogin == "1"
      ? AuthProviders.google
      : AuthProviders.apple;

  final _formKey = GlobalKey<FormState>();
  String? fcmToken = "";
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Theme.of(context).cardColor,
      body: Stack(
        children: [
          Column(
            children: [
              // Figma: 390x265 slot, art 274 wide (70% of frame) pinned 29 from
              // the top; it runs past 265 and is clipped by the sheet below.
              SizedBox(
                height: 283,
                width: double.infinity,
                child: ClipRect(
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.topCenter,
                    children: [
                      Positioned(
                        top: 66,
                        child: SvgPicture.asset(
                          Constant.themedSvg(context, AppAssets.loginHero),
                          width: context.width * 1.04,
                          colorMapper: context.colors.svgMapper,
                          errorBuilder: (_, __, ___) => SvgPicture.asset(
                            Constant.themedSvgFallback(AppAssets.loginHero),
                            width: context.width * 1.04,
                            colorMapper: context.colors.svgMapper,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(child: loginWidgets()),
            ],
          ),
          if (isLoading && authProvider != AuthProviders.phone)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.3),
                child: Center(
                  child: CircularProgressIndicator(
                    color: context.colors.brandBackgroundDefault,
                  ),
                ),
              ),
            ),
          // Figma insets the button 16 from the top of the image frame, which
          // starts below the status bar; the Stack is edge-to-edge, so add the
          // status-bar inset instead of hardcoding a guess.
          PositionedDirectional(
            top: MediaQuery.paddingOf(context).top + 10,
            end: 15,
            child: skipLoginText(),
          ),
        ],
      ),
    );
  }

  // Required fields filled → enable the Continue button. Phone mode needs the
  // number; email mode needs email + password. Format is still validated on tap.
  bool get _canProceed => showMobileNumberWidget
      ? editMobileTextEditingController.text.trim().isNotEmpty
      : (editEmailTextEditingController.text.trim().isNotEmpty &&
            editPasswordTextEditingController.text.isNotEmpty);

  Widget proceedBtn() {
    return (isLoading && authProvider == AuthProviders.phone)
        ? Container(
            height: 55,
            alignment: AlignmentDirectional.center,
            child: CircularProgressIndicator(),
          )
        : ListenableBuilder(
            listenable: Listenable.merge([
              editMobileTextEditingController,
              editEmailTextEditingController,
              editPasswordTextEditingController,
            ]),
            builder: (context, _) => darkBtnWidget(
              context,
              width: double.infinity,
              borderRadius: 15,
              enabled: _canProceed,
              title: getTranslatedValue(context, continueLabel),
              callback: () {
                // Sync authProvider with the current visible form
                if (showMobileNumberWidget &&
                    authProvider != AuthProviders.phone) {
                  authProvider = AuthProviders.phone;
                } else if (!showMobileNumberWidget &&
                    authProvider != AuthProviders.emailPassword) {
                  authProvider = AuthProviders.emailPassword;
                }

                _formKey.currentState!.save();
                if (_formKey.currentState!.validate()) {
                  if (authProvider == AuthProviders.phone) {
                    loginWithPhoneNumber();
                  } else if (authProvider == AuthProviders.emailPassword) {
                    loginWithEmailIdPassword();
                  }
                }
              },
            ),
          );
  }

  Widget skipLoginText() {
    return GestureDetector(
      onTap: () async {
        if (isLoading == false) {
          Constant.session.setBoolData(
            SessionManager.keySkipLogin,
            true,
            false,
          );
          await getRedirection();
        }
      },
      // Figma node 59:1155 — opaque pill, 24x8 padding, hairline border and a
      // soft downward shadow so it reads on top of the hero illustration.
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(1000),
          border: Border.all(color: context.colors.borderDefault, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
        child: CustomTextLabel(
          jsonKey: skipLoginLabel,
          style: AppTypography.labelLarge.copyWith(
            color: context.colors.foregroundPrimary,
          ),
        ),
      ),
    );
  }

  Widget loginWidgets() {
    return Container(
      clipBehavior: Clip.antiAliasWithSaveLayer,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
        ),
      ),
      // Figma pins the terms line to the bottom of the sheet: the content block
      // above it flexes to fill the height. Reproduced with a min-height equal
      // to the viewport + a Spacer, so the terms drops to the bottom when there
      // is slack and the whole sheet still scrolls when there isn't.
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: EdgeInsetsDirectional.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicHeight(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    getSizedBox(height: Constant.size10),
                    Padding(
                      padding: EdgeInsetsDirectional.only(start: 20, end: 20),
                      child: Column(
                        crossAxisAlignment: .start,
                        children: [
                          CustomTextLabel(
                            jsonKey: welcomeBackLabel,
                            style: AppTypography.headlineMedium.copyWith(
                              color: context.colors.foregroundPrimary,
                            ),
                          ),
                          getSizedBox(height: Constant.size5),
                          CustomTextLabel(
                            jsonKey: loginSubtitleLabel,
                            style: AppTypography.bodyMedium.copyWith(
                              color: context.colors.foregroundTertiary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (Constant.authTypePhoneLogin == "1" ||
                        Constant.authTypeEmailLogin == "1") ...[
                      getSizedBox(height: Constant.size10),
                      AnimatedOpacity(
                        opacity: showMobileNumberWidget ? 1.0 : 0.0,
                        duration: Duration(milliseconds: 300),
                        child: Visibility(
                          visible: showMobileNumberWidget,
                          child: Container(
                            margin: EdgeInsetsDirectional.only(
                              start: 20,
                              end: 20,
                            ),
                            child: mobilePasswordWidget(),
                          ),
                        ),
                      ),
                      AnimatedOpacity(
                        opacity: !showMobileNumberWidget ? 1.0 : 0.0,
                        duration: Duration(milliseconds: 300),
                        child: Visibility(
                          visible: !showMobileNumberWidget,
                          child: Container(
                            margin: EdgeInsetsDirectional.only(
                              start: 20,
                              end: 10,
                            ),
                            child: emailPasswordWidget(),
                          ),
                        ),
                      ),
                      getSizedBox(height: Constant.size15),
                      Padding(
                        padding: EdgeInsetsDirectional.only(start: 20, end: 20),
                        child: proceedBtn(),
                      ),
                      getSizedBox(height: Constant.size20),
                      GestureDetector(
                        onTap: () {
                          Navigator.of(context).pushNamed(
                            editProfileScreen,
                            arguments: [
                              !showMobileNumberWidget
                                  ? "email_register"
                                  : "mobile_register",
                              {
                                ApiAndParams.type: !showMobileNumberWidget
                                    ? "email"
                                    : "phone",
                                ApiAndParams.fcmToken:
                                    fcmToken, //Constant.session.getData(SessionManager.keyFCMToken),
                                ApiAndParams.languageId: Constant.session
                                    .getData(
                                      SessionManager.keyAdminLangIdForFcm,
                                    ),
                              },
                            ],
                          );
                        },
                        child: Padding(
                          padding: EdgeInsetsDirectional.only(end: 20),
                          child: Row(
                            crossAxisAlignment: .center,
                            mainAxisAlignment: .center,
                            children: [
                              CustomTextLabel(
                                jsonKey: dontHaveAccountLabel,
                                style: AppTypography.titleSmall.copyWith(
                                  color: context.colors.foregroundPrimary,
                                ),
                              ),
                              getSizedBox(width: 5),
                              CustomTextLabel(
                                jsonKey: createNewLabel,
                                style: AppTypography.titleSmall.copyWith(
                                  color: context.colors.brandBackgroundDefault,
                                  decoration: TextDecoration.underline,
                                  decorationColor:
                                      context.colors.brandBackgroundDefault,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      getSizedBox(height: Constant.size20),
                    ],
                    if ((Platform.isIOS &&
                            Constant.authTypeAppleLogin == "1") ||
                        Constant.authTypeGoogleLogin == "1" ||
                        (Constant.authTypeEmailLogin == "1" &&
                            Constant.authTypePhoneLogin == "1")) ...[
                      Padding(
                        padding: EdgeInsetsDirectional.only(start: 20, end: 20),
                        child: gradientDividerWidget(
                          context,
                          jsonKey: orContinueWithLabel,
                        ),
                      ),
                      getSizedBox(height: Constant.size20),
                      Padding(
                        padding: EdgeInsetsDirectional.only(start: 20, end: 20),
                        child: Row(
                          children: [
                            if (Platform.isIOS &&
                                Constant.authTypeAppleLogin == "1")
                              Expanded(
                                child: SocialMediaLoginButtonWidget(
                                  text: appleLabel,
                                  logo: AppAssets.appleLogoIcon,
                                  logoColor: context.colors.foregroundPrimary,
                                  onPressed: () async {
                                    setState(() {
                                      authProvider = AuthProviders.apple;
                                    });
                                    await signInWithApple(
                                      context: context,
                                      firebaseAuth: firebaseAuth,
                                      googleSignIn: googleSignIn,
                                    ).then((value) {
                                      debugPrint(
                                        "applelogindetail:${value.runtimeType}--${value}",
                                      );
                                      setState(() {
                                        isLoading = true;
                                      });
                                      if (value is UserCredential) {
                                        setState(() {
                                          isLoading = false;
                                        });
                                        debugPrint(
                                          "applelogindetailinsidetypecasting:${value.runtimeType}--${value}",
                                        );
                                        backendApiProcess(value.user);
                                      } else {
                                        setState(() {
                                          isLoading = false;
                                        });
                                        showMessage(
                                          context,
                                          value.toString(),
                                          MessageType.error,
                                        );
                                      }
                                    });
                                  },
                                ),
                              ),
                            if (Platform.isIOS &&
                                Constant.authTypeAppleLogin == "1" &&
                                (Constant.authTypeGoogleLogin == "1" ||
                                    (Constant.authTypeEmailLogin == "1" &&
                                        Constant.authTypePhoneLogin == "1")))
                              getSizedBox(width: 12),
                            if (Constant.authTypeGoogleLogin == "1")
                              Expanded(
                                child: SocialMediaLoginButtonWidget(
                                  text: googleLabel,
                                  logo: AppAssets.googleLogoIcon,
                                  onPressed: () async {
                                    setState(() {
                                      authProvider = AuthProviders.google;
                                    });
                                    signOut(
                                      googleSignIn: googleSignIn,
                                      authProvider: authProvider,
                                      firebaseAuth: firebaseAuth,
                                    ).then((value) async {
                                      await signInWithGoogle(
                                        context: context,
                                        firebaseAuth: firebaseAuth,
                                        googleSignIn: googleSignIn,
                                      ).then((value) {
                                        if (value is UserCredential) {
                                          backendApiProcess(value.user);
                                        } else {
                                          showMessage(
                                            context,
                                            value.toString(),
                                            MessageType.error,
                                          );
                                        }
                                      });
                                    });
                                  },
                                ),
                              ),
                            if (Constant.authTypeGoogleLogin == "1" &&
                                Constant.authTypeEmailLogin == "1" &&
                                Constant.authTypePhoneLogin == "1")
                              getSizedBox(width: 12),
                            if (Constant.authTypeEmailLogin == "1" &&
                                Constant.authTypePhoneLogin == "1")
                              Expanded(
                                child: showMobileNumberWidget
                                    ? SocialMediaLoginButtonWidget(
                                        text: emailLabel,
                                        logo: AppAssets.emailLogoIcon,
                                        logoColor:
                                            context.colors.foregroundPrimary,
                                        onPressed: () async {
                                          setState(() {
                                            authProvider =
                                                AuthProviders.emailPassword;
                                            showMobileNumberWidget = false;
                                          });
                                        },
                                      )
                                    : SocialMediaLoginButtonWidget(
                                        text: phoneLabel,
                                        logo: AppAssets.phoneLogoIcon,
                                        logoColor:
                                            context.colors.foregroundPrimary,
                                        onPressed: () async {
                                          setState(() {
                                            authProvider = AuthProviders.phone;
                                            showMobileNumberWidget = true;
                                          });
                                        },
                                      ),
                              ),
                          ],
                        ),
                      ),
                    ],
                    // Takes up the leftover height so the terms line lands at the
                    // bottom; collapses to nothing once the content fills the sheet.
                    const Spacer(),
                    getSizedBox(height: Constant.size20),
                    Padding(
                      padding: EdgeInsetsDirectional.only(start: 30, end: 30),
                      child: Center(
                        child: RichText(
                          textAlign: TextAlign.start,
                          text: TextSpan(
                            style: AppTypography.bodyMedium.copyWith(
                              color: context.colors.foregroundTertiary,
                            ),
                            text:
                                "${getTranslatedValue(context, agreementMessage1Label)}\n",
                            children: <TextSpan>[
                              TextSpan(
                                text: getTranslatedValue(
                                  context,
                                  termsOfServiceLabel,
                                ),
                                style: AppTypography.labelLarge.copyWith(
                                  color: context.colors.brandBackgroundDefault,
                                ),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () {
                                    Navigator.pushNamed(
                                      context,
                                      webViewScreen,
                                      arguments: getTranslatedValue(
                                        context,
                                        termsAndConditionsLabel,
                                      ),
                                    );
                                  },
                              ),
                              TextSpan(
                                text:
                                    "\t${getTranslatedValue(context, andLabel)}\t",
                                style: TextStyle(
                                  color: context.colors.foregroundTertiary,
                                ),
                              ),
                              TextSpan(
                                text: getTranslatedValue(
                                  context,
                                  privacyPolicyLabel,
                                ),
                                style: AppTypography.labelLarge.copyWith(
                                  color: context.colors.brandBackgroundDefault,
                                ),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () {
                                    Navigator.pushNamed(
                                      context,
                                      webViewScreen,
                                      arguments: getTranslatedValue(
                                        context,
                                        privacyPolicyLabel,
                                      ),
                                    );
                                  },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    getSizedBox(height: Constant.size20),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  mobilePasswordWidget() {
    return Column(
      mainAxisSize: .min,
      children: [
        AnimatedOpacity(
          opacity: showMobileNumberWidget ? 1.0 : 0.0,
          duration: Duration(milliseconds: 300),
          child: Visibility(
            visible: showMobileNumberWidget,
            child: premiumPhoneInputField(
              context,
              controller: editMobileTextEditingController,
              hintText: getTranslatedValue(context, phoneNumberHintLabel),
              onCountryChanged: (code) => selectedCountryCode = code,
              focusNode: Platform.isIOS ? focusNode : null,
              isLoading: isLoading,
              initialSelection: (widget.from != "header")
                  ? Constant.initialCountryCode
                  : CountryCode.fromDialCode(
                      Constant.session.getData(SessionManager.keyCountryCode),
                    ).code,
              validator: (value) {
                final result = showMobileNumberWidget
                    ? phoneValidation(value ?? "")
                    : optionalValidation(value ?? "");
                return result == null
                    ? null
                    : getTranslatedValue(context, enterValidMobileLabel);
              },
            ),
          ),
        ),
        (context.read<AppSettingsProvider>().settingsData?.phoneAuthPassword ==
                "1")
            ? getSizedBox(height: Constant.size20)
            : const SizedBox.shrink(),
        (context.read<AppSettingsProvider>().settingsData?.phoneAuthPassword ==
                "1")
            ? AnimatedOpacity(
                opacity: showMobileNumberWidget ? 1.0 : 0.0,
                duration: Duration(milliseconds: 300),
                child: Visibility(
                  visible: showMobileNumberWidget,
                  child: Consumer<PasswordShowHideProvider>(
                    builder: (context, provider, child) {
                      return premiumTextFieldWidget(
                        context,
                        controller: editPhonePasswordTextEditingController,
                        hint: getTranslatedValue(context, passwordHintLabel),
                        errorLabel: getTranslatedValue(
                          context,
                          enterValidPasswordLabel,
                        ),
                        validation:
                            (context
                                    .read<AppSettingsProvider>()
                                    .settingsData
                                    ?.phoneAuthPassword ==
                                "1")
                            ? (value) => emptyValidation(value)
                            : (value) => optionalValidation(value),
                        keyboardType: TextInputType.text,
                        prefixWidget: defaultImg(
                          image: AppAssets.lockIcon,
                          width: 20,
                          height: 20,
                          iconColor: context.colors.foregroundTertiary,
                        ),
                        obscureText: provider.isPasswordShowing(),
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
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
                ),
              )
            : const SizedBox.shrink(),
        (context.read<AppSettingsProvider>().settingsData?.phoneAuthPassword ==
                "1")
            ? getSizedBox(height: Constant.size10)
            : const SizedBox.shrink(),
        (context.read<AppSettingsProvider>().settingsData?.phoneAuthPassword ==
                "1")
            ? Align(
                alignment: AlignmentDirectional.centerEnd,
                child: GestureDetector(
                  onTap: () {
                    Navigator.of(context).pushNamed(
                      forgotPasswordScreen,
                      arguments: [true, "user_exist"],
                    );
                  },
                  child: CustomTextLabel(
                    jsonKey: forgotPasswordLabel,
                    style: AppTypography.labelLarge.copyWith(
                      color: context.colors.foregroundPrimary,
                      decoration: TextDecoration.underline,
                      decorationColor: context.colors.foregroundPrimary,
                    ),
                  ),
                ),
              )
            : const SizedBox.shrink(),
      ],
    );
  }

  emailPasswordWidget() {
    return Column(
      children: [
        premiumTextFieldWidget(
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
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email, AutofillHints.username],
        ),
        getSizedBox(height: Constant.size15),
        Consumer<PasswordShowHideProvider>(
          builder: (context, provider, child) {
            return premiumTextFieldWidget(
              context,
              controller: editPasswordTextEditingController,
              hint: getTranslatedValue(context, passwordHintLabel),
              errorLabel: getTranslatedValue(context, enterValidPasswordLabel),
              validation: (value) => emptyValidation(value),
              keyboardType: TextInputType.text,
              prefixWidget: defaultImg(
                image: AppAssets.lockIcon,
                width: 20,
                height: 20,
                iconColor: context.colors.foregroundTertiary,
              ),
              obscureText: provider.isPasswordShowing(),
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              suffixIcon: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => provider.togglePasswordVisibility(),
                child: defaultImg(
                  image: provider.isPasswordShowing() == true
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
        getSizedBox(height: Constant.size12),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: GestureDetector(
            onTap: () {
              Navigator.of(context).pushNamed(
                forgotPasswordScreen,
                arguments: [false, "user_exist"],
              );
            },
            child: CustomTextLabel(
              jsonKey: forgotPasswordLabel,
              style: AppTypography.titleSmall.copyWith(
                color: context.colors.foregroundPrimary,
                decoration: TextDecoration.underline,
                decorationColor: context.colors.foregroundPrimary,
              ),
            ),
          ),
        ),
        if (showOtpWidget) getSizedBox(height: Constant.size10),
        if (showOtpWidget)
          AnimatedOpacity(
            opacity: showOtpWidget ? 1.0 : 0.0,
            duration: Duration(milliseconds: 300),
            child: Visibility(
              visible: showOtpWidget,
              child: Column(
                children: [
                  SizedBox(height: Constant.size15),
                  CustomTextLabel(
                    jsonKey: emailVerificationNoteLabel,
                    style: AppTypography.labelLarge.copyWith(
                      color: context.colors.brandBackgroundDefault,
                    ),
                  ),
                  SizedBox(height: Constant.size15),
                  otpPinWidget(context: context, pinController: pinController),
                ],
              ),
            ),
          ),
      ],
    );
  }

  getRedirection() async {
    if (Constant.session.getBoolData(SessionManager.keySkipLogin) ||
        Constant.session.getBoolData(SessionManager.isUserLogin)) {
      Navigator.pushReplacementNamed(context, mainHomeScreen);
    } else {
      Navigator.pushNamedAndRemoveUntil(
        context,
        mainHomeScreen,
        (route) => false,
      );
    }
  }

  Future<bool> fieldValidation() async {
    bool checkInternet = await checkInternetConnection();
    if (!checkInternet) {
      showMessage(
        context,
        getTranslatedValue(context, checkInternetLabel),
        MessageType.warning,
      );
      return false;
    } else if (authProvider == AuthProviders.phone) {
      String? mobileValidate = await phoneValidation(
        editMobileTextEditingController.text,
      );
      if (mobileValidate == "") {
        showMessage(
          context,
          getTranslatedValue(context, enterValidMobileLabel),
          MessageType.warning,
        );
        return false;
      } else if (mobileValidate != null &&
          editMobileTextEditingController.text.length > 15) {
        showMessage(
          context,
          getTranslatedValue(context, enterValidMobileLabel),
          MessageType.warning,
        );
        return false;
      } else {
        return true;
      }
    } else if (authProvider == AuthProviders.emailPassword) {
      return true;
    } else {
      return false;
    }
  }

  loginWithPhoneNumber() async {
    var validation = await fieldValidation();
    if (validation) {
      if (isLoading) return;
      setState(() {
        isLoading = true;
      });
      firebaseLoginProcess();
    }
  }

  loginWithEmailIdPassword() async {
    var validation = (await fieldValidation());
    if (validation) {
      if (isLoading) return;
      setState(() {
        isLoading = true;
      });
      backendApiProcess(null);
    }
  }

  firebaseLoginProcess() async {
    setState(() {});
    if (editMobileTextEditingController.text.isNotEmpty) {
      if (context.read<AppSettingsProvider>().settingsData?.phoneAuthPassword ==
          "1") {
        callLoginApi(null);
      } else {
        if (context
                .read<AppSettingsProvider>()
                .settingsData
                ?.firebaseAuthentication ==
            "1") {
          await firebaseAuth.verifyPhoneNumber(
            timeout: Duration(minutes: 1, seconds: 30),
            phoneNumber:
                '${selectedCountryCode!.dialCode}${editMobileTextEditingController.text}',
            verificationCompleted: (PhoneAuthCredential credential) {},
            verificationFailed: (FirebaseAuthException e) {
              if (e.message!.contains("TOO_LONG") ||
                  e.message!.contains("TOO_SHORT")) {
                showMessage(
                  context,
                  getTranslatedValue(
                    context,
                    firebaseInvalidMobileNumberMessageLabel,
                  ),
                  MessageType.warning,
                );
              } else {
                showMessage(context, e.message!, MessageType.warning);
              }

              setState(() {
                isLoading = false;
              });
            },
            codeSent: (String verificationId, int? resendToken) {
              forceResendingToken = resendToken;
              isLoading = false;
              setState(() {
                otpVerificationId = verificationId;

                List<dynamic> firebaseArguments = [
                  firebaseAuth,
                  otpVerificationId,
                  editMobileTextEditingController.text,
                  selectedCountryCode!,
                  widget.from ?? null,
                ];
                Navigator.pushNamed(
                  context,
                  otpScreen,
                  arguments: firebaseArguments,
                );
              });
            },
            codeAutoRetrievalTimeout: (String verificationId) {
              if (mounted) {
                setState(() {
                  isLoading = false;
                });
              }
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
                      "$selectedCountryCode${editMobileTextEditingController.text}",
                },
              )
              .then((value) {
                if (value == "1") {
                  List<dynamic> firebaseArguments = [
                    firebaseAuth,
                    otpVerificationId,
                    editMobileTextEditingController.text,
                    selectedCountryCode!,
                    widget.from ?? null,
                  ];
                  Navigator.pushNamed(
                    context,
                    otpScreen,
                    arguments: firebaseArguments,
                  );
                } else {
                  setState(() {
                    isLoading = false;
                  });
                  showMessage(
                    context,
                    getTranslatedValue(context, smsGatewayErrorLabel),
                    MessageType.warning,
                  );
                }
              });
        }
      }
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  FocusNode focusNode = FocusNode();

  @override
  void initState() {
    focusNode.addListener(() {
      bool hasFocus = focusNode.hasFocus;
      if (hasFocus) {
        KeyboardOverlay.showOverlay(context);
      } else {
        KeyboardOverlay.removeOverlay();
      }
    });
    fcmTokendata();
    _ensureGoogleSignInInitialized();
    super.initState();
  }

  // Initialize GoogleSignIn once
  static bool _isGoogleSignInInitialized = false;

  Future<void> _ensureGoogleSignInInitialized() async {
    if (!_isGoogleSignInInitialized) {
      await googleSignIn.initialize();
      _isGoogleSignInInitialized = true;
    }
  }

  backendApiProcess(User? user) async {
    if (showOtpWidget && pinController.text.isNotEmpty) {
      context
          .read<UserProfileProvider>()
          .verifyRegisteredEmailProvider(
            context: context,
            params: {
              ApiAndParams.email: editEmailTextEditingController.text,
              ApiAndParams.code: pinController.text,
            },
            from: "login",
          )
          .then((value) async {
            await callLoginApi(user);
          });
    } else {
      await callLoginApi(user);
    }
  }

  Future<String> getFCMToken() async {
    try {
      return await FirebaseMessaging.instance.getToken() ?? "";
    } catch (e) {
      return "";
    }
  }

  fcmTokendata() async {
    fcmToken = await getFCMToken();
  }

  String _getAdminLangId() {
    final fromSession = Constant.session.getData(
      SessionManager.keyAdminLangIdForFcm,
    );
    if (fromSession.isNotEmpty) return fromSession;
    // Fallback: read from LanguageProvider if session is empty
    final selectedId = Constant.session.getData(
      SessionManager.keySelectedLanguageId,
    );
    final languages = context.read<LanguageProvider>().languages;
    for (var lang in languages) {
      final isMatch = selectedId.isNotEmpty
          ? lang.id.toString() == selectedId
          : lang.isDefault == "1";
      if (isMatch) return lang.adminLangIdForFcm ?? "";
    }
    return "";
  }

  Future callLoginApi(User? user) async {
    Map<String, String> params = {
      ApiAndParams.id: authProvider == AuthProviders.phone
          ? editMobileTextEditingController.text
          : authProvider == AuthProviders.emailPassword
          ? editEmailTextEditingController.text
          : user?.email.toString() ?? "",
      ApiAndParams.type: authProvider == AuthProviders.phone
          ? "phone"
          : authProvider == AuthProviders.google
          ? "google"
          : authProvider == AuthProviders.apple
          ? "apple"
          : authProvider == AuthProviders.emailPassword
          ? "email"
          : "",
      ApiAndParams.platform: Platform.isAndroid ? "android" : "ios",
      // Use session FCM token as fallback if fcmTokendata() hasn't resolved yet
      ApiAndParams.fcmToken: (fcmToken != null && fcmToken!.isNotEmpty)
          ? fcmToken!
          : Constant.session.getData(SessionManager.keyFCMToken),
      ApiAndParams.languageId: _getAdminLangId(),
    };

    if (authProvider == AuthProviders.emailPassword) {
      params[ApiAndParams.password] = editPasswordTextEditingController.text
          .trim();
    }
    if (authProvider == AuthProviders.phone) {
      params[ApiAndParams.password] = editPhonePasswordTextEditingController
          .text
          .trim();
      params[ApiAndParams.phoneAuthType] =
          (context
                  .read<AppSettingsProvider>()
                  .settingsData
                  ?.phoneAuthPassword ==
              "1")
          ? "phone_auth_password"
          : "phone_auth_otp";
    }

    await context
        .read<UserProfileProvider>()
        .loginApi(context: context, params: params)
        .then((value) async {
          isLoading = false;
          setState(() {});
          if (value == 1) {
            if (widget.from == "add_to_cart") {
              mergeGuestCartIntoAccount(context).then((value) {
                Navigator.pop(context);
                Navigator.pop(context);
              });
            } else if (Constant.session.getBoolData(
              SessionManager.isUserLogin,
            )) {
              if (context.read<CartListProvider>().cartList.isNotEmpty) {
                mergeGuestCartIntoAccount(context).then(
                  (value) => Navigator.of(context).pushNamedAndRemoveUntil(
                    mainHomeScreen,
                    (Route<dynamic> route) => false,
                  ),
                );
              } else {
                Navigator.of(context).pushNamedAndRemoveUntil(
                  mainHomeScreen,
                  (Route<dynamic> route) => false,
                );
              }
            }
          } else if (value == 2) {
            showOtpWidget = true;
            setState(() {});
          } else if (value == 3) {
            Navigator.of(context).pushNamed(
              forgotPasswordScreen,
              arguments: [true, "user_exist_password_blank"],
            );
          } else if (value == 4) {
            showMessage(
              context,
              getTranslatedValue(context, invalidPasswordLabel),
              MessageType.warning,
            );
          } else if (value == 5) {
            showMessage(
              context,
              getTranslatedValue(context, userDeactivatedLabel),
              MessageType.warning,
            );
          } else if (value == 6) {
            showMessage(
              context,
              getTranslatedValue(context, userExistWithGoogleLabel),
              MessageType.warning,
            );
          } else {
            setState(() {
              isLoading = false;
            });
            if (user != null) {
              Constant.session.setData(
                SessionManager.keyUserImage,
                firebaseAuth.currentUser!.photoURL.toString(),
                false,
              );

              Navigator.of(context).pushNamed(
                editProfileScreen,
                arguments: [
                  widget.from ?? "register",
                  {
                    ApiAndParams.id: authProvider == AuthProviders.phone
                        ? editMobileTextEditingController.text
                        : user.email.toString(),
                    ApiAndParams.type: authProvider == AuthProviders.phone
                        ? "phone"
                        : authProvider == AuthProviders.google
                        ? "google"
                        : "apple",
                    ApiAndParams.name:
                        firebaseAuth.currentUser!.displayName ?? "",
                    ApiAndParams.email: firebaseAuth.currentUser!.email ?? "",
                    ApiAndParams.countryCode: "",
                    ApiAndParams.mobile:
                        firebaseAuth.currentUser!.phoneNumber ?? "",
                    ApiAndParams.platform: Platform.isAndroid
                        ? "android"
                        : "ios",
                    ApiAndParams.fcmToken:
                        fcmToken, //Constant.session.getData(SessionManager.keyFCMToken),
                    ApiAndParams.languageId: Constant.session.getData(
                      SessionManager.keyAdminLangIdForFcm,
                    ),
                  },
                ],
              );
            } else {
              if (value == 0) {
                showMessage(
                  context,
                  getTranslatedValue(context, userNotRegisteredLabel),
                  MessageType.warning,
                );
              } else {
                showMessage(
                  context,
                  getTranslatedValue(context, somethingWentWrongLabel),
                  MessageType.warning,
                );
              }
            }
          }
        });
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      DiagnosticsProperty<CountryCode?>(
        'selectedCountryCode',
        selectedCountryCode,
      ),
    );
  }
}
