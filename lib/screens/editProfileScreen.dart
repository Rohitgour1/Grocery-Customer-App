import 'package:image_picker_platform_interface/src/types/image_source.dart'
    as ip;
import 'package:project/helper/utils/generalImports.dart';
import 'package:project/helper/utils/keyboardOverlay.dart';

class EditProfile extends StatefulWidget {
  final String? from;
  final Map<String, String>? loginParams;

  const EditProfile({Key? key, this.from, this.loginParams}) : super(key: key);

  @override
  State<EditProfile> createState() => _EditProfileState();
}

class _EditProfileState extends State<EditProfile> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController editUserNameTextEditingController =
      TextEditingController();
  late TextEditingController editEmailTextEditingController =
      TextEditingController();
  late TextEditingController editMobileTextEditingController =
      TextEditingController();

  final TextEditingController editPasswordTextEditingController =
      TextEditingController();

  final TextEditingController editConfirmPasswordTextEditingController =
      TextEditingController();
  late TextEditingController editFriendsCodeTextEditingController =
      TextEditingController();

  CountryCode? selectedCountryCode;
  bool isLoading = false;
  String tempName = "";
  String tempEmail = "";
  String tempMobile = "";
  String selectedImagePath = "";

  bool isEditable = false;

  /// True when the number came in already verified (OTP step), so the field
  /// stays read-only for the whole session on this screen.
  bool _phonePrefilled = false;

  /// Admin-defined customer fields. The form renders nothing when none are
  /// configured, so this is safe to keep mounted in every flow.
  final GlobalKey<CustomFieldsFormState> _customFieldsKey =
      GlobalKey<CustomFieldsFormState>();

  final FirebaseAuth firebaseAuth = FirebaseAuth.instance;
  String otpVerificationId = "";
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

    // Prefill synchronously and write into the existing controllers instead of
    // replacing them a frame later: the fields and the register-gate then see
    // the prefilled values on the very first build, and nothing has to re-bind
    // to a second set of controllers.
    if (Constant.session.isUserLoggedIn()) {
      isEditable =
          Constant.session.getData(SessionManager.keyLoginType) == "phone";
    } else {
      isEditable = widget.loginParams?[ApiAndParams.type] == "phone";
    }

    tempName = widget.from == "header"
        ? Constant.session.getData(SessionManager.keyUserName)
        : widget.loginParams?[ApiAndParams.name] ?? "";
    tempEmail = widget.from == "header"
        ? Constant.session.getData(SessionManager.keyEmail)
        : widget.loginParams?[ApiAndParams.email] ?? "";
    tempMobile = widget.from == "header"
        ? Constant.session.getData(SessionManager.keyPhone)
        : widget.loginParams?[ApiAndParams.mobile] ?? "";

    editUserNameTextEditingController.text = tempName;
    editEmailTextEditingController.text = tempEmail;
    editMobileTextEditingController.text = tempMobile;

    // The number is locked only when it arrived verified from the OTP step.
    // Deriving this from the live field text instead would disable the input
    // the moment the user typed a digit and something rebuilt the screen.
    _phonePrefilled = tempMobile.isNotEmpty;

    selectedImagePath = "";
  }

  bool get isRegisterFlow =>
      widget.from == "register" ||
      widget.from == "email_register" ||
      widget.from == "mobile_register" ||
      widget.from == "register_header" ||
      widget.from == "add_to_cart_register";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).cardColor,
      appBar: getAppBar(
        context: context,
        // Figma 62-1324: register flow shows back button only; the title moves
        // into the body next to the subtitle.
        title: isRegisterFlow
            ? const SizedBox.shrink()
            : CustomTextLabel(
                text: getTranslatedValue(context, editProfileLabel),
                style: AppTypography.titleLarge.copyWith(
                  color: context.colors.foregroundPrimary,
                ),
              ),
        showBackButton: true,
      ),
      body: ListView(
        padding: EdgeInsets.symmetric(
          horizontal: Constant.size20,
          vertical: Constant.size15,
        ),
        children: [
          if (isRegisterFlow)
            Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 20),
              child: Column(
                mainAxisSize: .min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CustomTextLabel(
                    text: getTranslatedValue(context, createAccountLabel),
                    softWrap: true,
                    style: AppTypography.headlineMedium.copyWith(
                      color: context.colors.foregroundPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  CustomTextLabel(
                    jsonKey: createAccountSubtitleLabel,
                    softWrap: true,
                    style: AppTypography.bodyMedium.copyWith(
                      color: context.colors.foregroundTertiary,
                    ),
                  ),
                ],
              ),
            )
          else
            imgWidget(),
          Padding(
            padding: EdgeInsets.symmetric(vertical: Constant.size5),
            child: Column(
              mainAxisSize: .min,
              children: [
                userInfoWidget(),
                const SizedBox(height: 40),
                proceedBtn(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  firebaseLoginProcess() async {
    setState(() {
      isLoading = true;
    });
    if (editMobileTextEditingController.text.isNotEmpty) {
      if (context
              .read<AppSettingsProvider>()
              .settingsData!
              .firebaseAuthentication ==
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
            });
            _openPhoneOtpScreen(verificationId);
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
                setState(() {
                  isLoading = false;
                });
                _openPhoneOtpScreen("");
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
      } else {
        setState(() {
          isLoading = false;
        });
        showMessage(
          context,
          getTranslatedValue(context, somethingWentWrongLabel),
          MessageType.warning,
        );
      }
    }
  }

  // Phone register: hand the verified-OTP + full register payload to the shared
  // OTP screen, which submits registerAccountApi after the code is verified.
  void _openPhoneOtpScreen(String verificationId) {
    final Map<String, String> registerParams = {
      ...?widget.loginParams,
      ApiAndParams.type: "phone",
      ApiAndParams.mobile: editMobileTextEditingController.text.trim(),
      ApiAndParams.countryCode: selectedCountryCode!.dialCode.toString(),
      ApiAndParams.fcmToken: Constant.session.getData(
        SessionManager.keyFCMToken,
      ),
    };
    if (editFriendsCodeTextEditingController.text.trim().isNotEmpty) {
      registerParams[ApiAndParams.friendsCode] =
          editFriendsCodeTextEditingController.text.trim();
    }
    // Already validated in _onProceed; this only copies the answers across, as
    // the OTP screen is what actually posts the registration.
    _applyCustomFields(registerParams);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OtpVerificationScreen(
          firebaseAuth: firebaseAuth,
          otpVerificationId: verificationId,
          phoneNumber: editMobileTextEditingController.text.trim(),
          selectedCountryCode: selectedCountryCode!,
          from: "mobile_register",
          channel: "phone",
          registerParams: registerParams,
          imagePath: selectedImagePath,
          customFieldFiles: _customFieldFiles,
        ),
      ),
    );
  }

  // Email register: account already created (verification mail sent); the OTP
  // screen verifies the emailed code.
  void _openEmailOtpScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OtpVerificationScreen(
          firebaseAuth: firebaseAuth,
          otpVerificationId: "",
          phoneNumber: "",
          selectedCountryCode: selectedCountryCode!,
          from: "email_register",
          channel: "email",
          destination: editEmailTextEditingController.text.trim(),
        ),
      ),
    );
  }

  /* customSMSBackendApiProcess() async {
    Map<String, String> params = {
      ApiAndParams.type: "phone",
      ApiAndParams.mobile: editMobileTextEditingController.text,
      ApiAndParams.countryCode: selectedCountryCode!.dialCode.toString(),
    };

    await context.read<UserProfileProvider>().verifyUserProvider(context: context, params: params).then((value) async {
      if (value[ApiAndParams.status].toString() == "1") {
        return true;
      } else {
        return false;
      }
    });
  } */

  // ── Button enable logic ─────────────────────────────────────────────────
  // Mirrors each field's own validator so the button darkens exactly when all
  // *required & visible* fields are non-empty. Format is still checked on tap.
  bool get _passwordShown =>
      widget.from == "email_register" ||
      context.read<AppSettingsProvider>().settingsData?.phoneAuthPassword ==
          "1";

  bool get _phoneRequired =>
      widget.from == "mobile_register" ||
      (widget.from == "register" &&
          widget.loginParams?[ApiAndParams.type] != "google");

  bool get _emailRequired =>
      !(widget.from == "mobile_register" || widget.from == "register");

  bool get _canRegister {
    final bool nameOk = editUserNameTextEditingController.text
        .trim()
        .isNotEmpty;
    final bool phoneOk =
        !_phoneRequired ||
        editMobileTextEditingController.text.trim().isNotEmpty;
    final String emailText = editEmailTextEditingController.text.trim();
    final bool emailOk = _emailRequired
        ? emailValidation(emailText) == null
        : optionalEmailValidation(emailText) == null;
    final bool passwordOk =
        !_passwordShown ||
        (editPasswordTextEditingController.text.isNotEmpty &&
            editConfirmPasswordTextEditingController.text.isNotEmpty);

    return nameOk && phoneOk && emailOk && passwordOk;
  }

  proceedBtn() {
    final String btnTitle = getTranslatedValue(
      context,
      (widget.from == "email_register")
          ? submitSecurelyLabel
          : isRegisterFlow
          ? submitSecurelyLabel
          : updateLabel,
    );
    return Consumer<UserProfileProvider>(
      builder: (context, userProfileProvider, _) {
        if (userProfileProvider.profileState == ProfileState.loading) {
          return const Center(child: CircularProgressIndicator());
        }
        return isRegisterFlow
            ? ListenableBuilder(
                listenable: Listenable.merge([
                  editUserNameTextEditingController,
                  editMobileTextEditingController,
                  editEmailTextEditingController,
                  editPasswordTextEditingController,
                  editConfirmPasswordTextEditingController,
                ]),
                builder: (context, _) => darkBtnWidget(
                  context,
                  width: double.infinity,
                  enabled: _canRegister,
                  otherWidgets: isLoading
                      ? CircularProgressIndicator(
                          color: Theme.of(context).cardColor,
                        )
                      : null,
                  title: btnTitle,
                  callback: _onProceed,
                ),
              )
            : gradientBtnWidget(
                context,
                10,
                otherWidgets: isLoading
                    ? CircularProgressIndicator(color: Colors.white)
                    : null,
                title: btnTitle,
                callback: _onProceed,
              );
      },
    );
  }

  /// Files picked for file-type custom fields, as multipart part names. Empty
  /// when the module has no such fields or the user left them alone.
  Map<String, String> get _customFieldFiles =>
      _customFieldsKey.currentState?.fileParams ?? const {};

  /// Copy the custom field answers into [params]. Returns false when a required
  /// one is blank — the form has already marked it inline, so the caller only
  /// needs to stop.
  bool _applyCustomFields(Map<String, String> params) {
    final CustomFieldsFormState? form = _customFieldsKey.currentState;
    if (form == null) return true;
    if (!form.validate()) return false;

    final String values = form.valuesJson;
    // Skip the param entirely rather than post an empty object, which on edit
    // would read as "clear everything".
    if (values.isNotEmpty) {
      params[ApiAndParams.customFieldValues] = values;
    }
    return true;
  }

  Future<void> _onProceed() async {
    final userProfileProvider = context.read<UserProfileProvider>();
    try {
      if (await fieldValidation()) {
        _formKey.currentState!.save();
        if (_formKey.currentState!.validate()) {
          widget.loginParams?[ApiAndParams.name] =
              editUserNameTextEditingController.text.trim();

          if (widget.loginParams?[ApiAndParams.type] == "phone" ||
              Constant.session.getData(SessionManager.keyLoginType) ==
                  "phone") {
            if (editEmailTextEditingController.text.isNotEmpty) {
              widget.loginParams?[ApiAndParams.email] =
                  editEmailTextEditingController.text.trim();
            }
          } else {
            widget.loginParams?[ApiAndParams.email] =
                editEmailTextEditingController.text.trim();
          }

          if (widget.loginParams?[ApiAndParams.type] != "phone" ||
              Constant.session.getData(SessionManager.keyLoginType) !=
                  "phone") {
            if (editMobileTextEditingController.text.isNotEmpty) {
              widget.loginParams?[ApiAndParams.mobile] =
                  editMobileTextEditingController.text.trim();
            }
          } else {
            widget.loginParams?[ApiAndParams.mobile] =
                editMobileTextEditingController.text.trim();
          }

          if (widget.from == "email_register" ||
              widget.from == "mobile_register") {
            widget.loginParams?[ApiAndParams.password] =
                editPasswordTextEditingController.text.trim();
          }

          // Register flows post `widget.loginParams`; the profile flows below
          // build their own map and apply the fields there.
          if (isRegisterFlow &&
              !_applyCustomFields(widget.loginParams ?? <String, String>{})) {
            return;
          }

          if (widget.from == "email_register") {
            if (editFriendsCodeTextEditingController.text.trim().isNotEmpty) {
              widget.loginParams?[ApiAndParams.friendsCode] =
                  editFriendsCodeTextEditingController.text.trim();
            }
            // Create the account (sends the verification mail), then verify the
            // emailed OTP on the shared OTP screen.
            userProfileProvider
                .registerAccountApi(
                  context: context,
                  params: widget.loginParams ?? {},
                  selectedImagePath: selectedImagePath,
                  customFieldFiles: _customFieldFiles,
                )
                .then((value) {
                  if (value == "1") {
                    _openEmailOtpScreen();
                  }
                });
          } else if (widget.from == "mobile_register") {
            // Sends the phone OTP, then pushes the shared OTP screen (which
            // registers on verify).
            firebaseLoginProcess();
          } else if (widget.from == "register" ||
              widget.from == "register_header" ||
              widget.from == "add_to_cart_register") {
            widget.loginParams?[ApiAndParams.countryCode] = selectedCountryCode!
                .dialCode
                .toString();
            if (editFriendsCodeTextEditingController.text.trim().isNotEmpty) {
              widget.loginParams?[ApiAndParams.friendsCode] =
                  editFriendsCodeTextEditingController.text.trim();
            }
            userProfileProvider
                .registerAccountApi(
                  context: context,
                  params: widget.loginParams ?? {},
                  selectedImagePath: selectedImagePath,
                  customFieldFiles: _customFieldFiles,
                )
                .then((value) async {
                  // Fix: provider may have already navigated inside registerAccountApi
                  if (!mounted) return;
                  if (value != "0") {
                    if (context.read<CartListProvider>().cartList.isNotEmpty) {
                      mergeGuestCartIntoAccount(context).then((value) {
                        if (!mounted) return null;
                        if (widget.from == "add_to_cart_register") {
                          Navigator.pop(context);
                          Navigator.pop(context);
                        } else {
                          return Navigator.of(context).pushNamedAndRemoveUntil(
                            mainHomeScreen,
                            (Route<dynamic> route) => false,
                          );
                        }
                      });
                    } else {
                      Navigator.of(context).pushNamedAndRemoveUntil(
                        mainHomeScreen,
                        (Route<dynamic> route) => false,
                      );
                    }

                    if (!mounted) return;
                    if (Constant.session.isUserLoggedIn()) {
                      await context.read<CartProvider>().getCartListProvider(
                        context: context,
                      );
                    } else {
                      if (context
                          .read<CartListProvider>()
                          .cartList
                          .isNotEmpty) {
                        await context
                            .read<CartProvider>()
                            .getGuestCartListProvider(context: context);
                      }
                    }
                  }
                })
                .catchError((e) {
                  // Fix: spinner stuck when registerAccountApi throws (network error etc.)
                  if (!mounted) return;
                  userProfileProvider.changeState();
                  showMessage(context, e.toString(), MessageType.error);
                });
          } else if (widget.from == "add_to_cart") {
            Map<String, String> params = {};
            params[ApiAndParams.name] = editUserNameTextEditingController.text
                .trim();
            params[ApiAndParams.email] = editEmailTextEditingController.text
                .trim();
            params[ApiAndParams.mobile] = editMobileTextEditingController.text
                .trim();
            params[ApiAndParams.countryCode] = selectedCountryCode!.dialCode
                .toString();
            if (!_applyCustomFields(params)) return;
            userProfileProvider
                .updateUserProfile(
                  context: context,
                  selectedImagePath: selectedImagePath,
                  params: params,
                  customFieldFiles: _customFieldFiles,
                )
                .then((value) {
                  if (context.read<CartListProvider>().cartList.isNotEmpty) {
                    mergeGuestCartIntoAccount(context).then((value) {
                      Navigator.pop(context);
                      Navigator.pop(context);
                    });
                  } else {
                    Navigator.of(context).pushNamedAndRemoveUntil(
                      mainHomeScreen,
                      (Route<dynamic> route) => false,
                    );
                  }
                });

            if (Constant.session.isUserLoggedIn()) {
              await context.read<CartProvider>().getCartListProvider(
                context: context,
              );
            } else {
              if (context.read<CartListProvider>().cartList.isNotEmpty) {
                await context.read<CartProvider>().getGuestCartListProvider(
                  context: context,
                );
              }
            }
          } else {
            Map<String, String> params = {};
            params[ApiAndParams.name] = editUserNameTextEditingController.text
                .trim();
            params[ApiAndParams.email] = editEmailTextEditingController.text
                .trim();
            params[ApiAndParams.mobile] = editMobileTextEditingController.text
                .trim();
            params[ApiAndParams.countryCode] = selectedCountryCode!.dialCode
                .toString();
            if (!_applyCustomFields(params)) return;
            userProfileProvider
                .updateUserProfile(
                  context: context,
                  selectedImagePath: selectedImagePath,
                  params: params,
                  customFieldFiles: _customFieldFiles,
                )
                .then((value) async {
                  if (value is bool) {
                    if (widget.from != "header" &&
                        Constant.session.getData(SessionManager.keyLatitude) ==
                            "0" &&
                        Constant.session.getData(SessionManager.keyLongitude) ==
                            "0" &&
                        Constant.session.getData(SessionManager.keyAddress) ==
                            "") {
                      Navigator.of(context).pushNamedAndRemoveUntil(
                        confirmLocationScreen,
                        (Route<dynamic> route) => false,
                        arguments: [null, "location"],
                      );
                    } else {
                      if (widget.from == "header") {
                        showMessage(
                          context,
                          getTranslatedValue(
                            context,
                            profileUpdatedSuccessfullyLabel,
                          ),
                          MessageType.success,
                        );
                        if (context
                            .read<CartListProvider>()
                            .cartList
                            .isNotEmpty) {
                          mergeGuestCartIntoAccount(context).then(
                            (value) =>
                                Navigator.of(context).pushNamedAndRemoveUntil(
                                  mainHomeScreen,
                                  (Route<dynamic> route) => false,
                                ),
                          );
                        } else {
                          if (widget.from == "header") {
                            showMessage(
                              context,
                              getTranslatedValue(
                                context,
                                profileUpdatedSuccessfullyLabel,
                              ),
                              MessageType.success,
                            );
                          } else {
                            Navigator.of(context).pushNamedAndRemoveUntil(
                              mainHomeScreen,
                              (Route<dynamic> route) => false,
                            );
                          }
                        }
                      } else if (widget.from == "add_to_cart") {
                        mergeGuestCartIntoAccount(context).then((value) {
                          Navigator.pop(context);
                          Navigator.pop(context);
                          Navigator.pop(context);
                        });
                      } else {
                        showMessage(
                          context,
                          getTranslatedValue(
                            context,
                            profileUpdatedSuccessfullyLabel,
                          ),
                          MessageType.success,
                        );
                      }
                    }
                    userProfileProvider.changeState();
                  } else {
                    userProfileProvider.changeState();
                    showMessage(context, value.toString(), MessageType.warning);
                  }

                  if (Constant.session.isUserLoggedIn()) {
                    await context.read<CartProvider>().getCartListProvider(
                      context: context,
                    );
                  } else {
                    if (context.read<CartListProvider>().cartList.isNotEmpty) {
                      await context
                          .read<CartProvider>()
                          .getGuestCartListProvider(context: context);
                    }
                  }
                });
          }
        }
      }
    } catch (e) {
      userProfileProvider.changeState();
      showMessage(context, e.toString(), MessageType.error);
    }
  }

  userInfoWidget() {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          premiumTextFieldWidget(
            context,
            controller: editUserNameTextEditingController,
            hint: getTranslatedValue(context, userNameLabel),
            errorLabel: getTranslatedValue(context, enterUserNameLabel),
            validation: (value) => emptyValidation(value),
            keyboardType: TextInputType.name,
            prefixIcon: Icons.person_outline_rounded,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
          ),
          SizedBox(height: Constant.size15),
          mobileNoWidget(context),
          SizedBox(height: Constant.size15),
          premiumTextFieldWidget(
            context,
            controller: editEmailTextEditingController,
            hint: getTranslatedValue(context, emailAddressHintLabel),
            errorLabel: getTranslatedValue(context, enterValidEmailLabel),
            validation:
                (widget.from == "mobile_register" ||
                    (widget.from == "register"))
                ? (value) => optionalEmailValidation(value)
                : (value) => emailValidation(value),
            keyboardType: TextInputType.emailAddress,
            prefixWidget: defaultImg(
              image: AppAssets.emailOutlineIcon,
              width: 20,
              height: 20,
              iconColor: context.colors.foregroundTertiary,
            ),
            textInputAction: TextInputAction.next,
            enabled: (tempEmail.isEmpty || isEditable),
            autofillHints: const [AutofillHints.email],
          ),
          if (widget.from == "email_register" ||
              ( /* widget.from == "mobile_register" &&  */ (context
                      .read<AppSettingsProvider>()
                      .settingsData
                      ?.phoneAuthPassword ==
                  "1")) /*  || widget.from == "register" */ ) ...[
            SizedBox(height: Constant.size15),
            ChangeNotifierProvider<PasswordShowHideProvider>(
              create: (context) => PasswordShowHideProvider(),
              child: Consumer<PasswordShowHideProvider>(
                builder: (context, provider, child) {
                  return premiumTextFieldWidget(
                    context,
                    controller: editPasswordTextEditingController,
                    hint: getTranslatedValue(context, createPasswordHintLabel),
                    errorLabel: getTranslatedValue(
                      context,
                      enterValidPasswordLabel,
                    ),
                    validation:
                        (widget.from == "email_register" ||
                            (context
                                    .read<AppSettingsProvider>()
                                    .settingsData
                                    ?.phoneAuthPassword ==
                                "1"))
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
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.newPassword],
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
            ),
            SizedBox(height: Constant.size15),
            ChangeNotifierProvider<PasswordShowHideProvider>(
              create: (context) => PasswordShowHideProvider(),
              child: Consumer<PasswordShowHideProvider>(
                builder: (context, provider, child) {
                  return premiumTextFieldWidget(
                    context,
                    controller: editConfirmPasswordTextEditingController,
                    hint: getTranslatedValue(context, confirmPasswordLabel),
                    errorLabel: getTranslatedValue(
                      context,
                      enterValidConfirmPasswordLabel,
                    ),
                    validation:
                        (widget.from == "email_register" ||
                            (context
                                    .read<AppSettingsProvider>()
                                    .settingsData
                                    ?.phoneAuthPassword ==
                                "1"))
                        ? (value) => validateConfirmPassword(
                            value,
                            editPasswordTextEditingController.text,
                          )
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
                    autofillHints: const [AutofillHints.newPassword],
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
            ),
          ],
          /* (widget.from != "header") ?  */ SizedBox(
            height: Constant.size15,
          ) /*  : const SizedBox.shrink() */,
          (widget.from != "header")
              ? premiumTextFieldWidget(
                  context,
                  controller: editFriendsCodeTextEditingController,
                  hint: getTranslatedValue(context, friendsCodeLabel),
                  errorLabel: getTranslatedValue(
                    context,
                    enterFriendsCodeLabel,
                  ),
                  validation: (value) => optionalValidation(value),
                  keyboardType: TextInputType.text,
                  prefixIcon: Icons.card_giftcard_rounded,
                  textInputAction: TextInputAction.done,
                )
              : const SizedBox.shrink(),
          SizedBox(height: Constant.size15),
          CustomFieldsForm(
            key: _customFieldsKey,
            module: ApiAndParams.customFieldModuleCustomer,
            // Editing prefills from what the API last returned; registering has
            // nothing stored yet.
            initialValues: isRegisterFlow
                ? CustomFieldValues.empty
                : Constant.session.getCustomFieldValues(),
          ),
        ],
      ),
    );
  }

  Widget mobileNoWidget(BuildContext context) {
    final bool isPhoneLocked = isEditable && _phonePrefilled;
    return premiumPhoneInputField(
      context,
      controller: editMobileTextEditingController,
      hintText: getTranslatedValue(context, phoneNumberHintLabel),
      onCountryChanged: (code) => selectedCountryCode = code,
      focusNode: Platform.isIOS ? focusNode : null,
      isLoading: isLoading,
      countryEnabled: !isPhoneLocked,
      fieldEnabled: !isPhoneLocked,
      initialSelection:
          (widget.from == "header" &&
              Constant.session
                  .getData(SessionManager.keyCountryCode)
                  .isNotEmpty)
          ? Constant.getIsoFromDialCode(
              Constant.session.getData(SessionManager.keyCountryCode),
            )
          : widget.loginParams?[ApiAndParams.countryCode] != null
          ? Constant.getIsoFromDialCode(
              widget.loginParams?[ApiAndParams.countryCode] ??
                  Constant.initialCountryCode,
            )
          : Constant.initialCountryCode,
      validator: (value) {
        final result =
            (widget.from == "mobile_register" ||
                (widget.from == "register" &&
                    widget.loginParams?[ApiAndParams.type] != "google"))
            ? phoneValidation(value ?? "")
            : optionalValidation(value ?? "");
        return result == null
            ? null
            : getTranslatedValue(context, enterValidMobileLabel);
      },
    );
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
    } else {
      return true;
    }
  }

  imgWidget() {
    return Center(
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 15, end: 15),
            child: ClipRRect(
              borderRadius: Constant.borderRadius10,
              clipBehavior: Clip.antiAliasWithSaveLayer,
              child: selectedImagePath.isEmpty
                  ? setNetworkImg(
                      height: 100,
                      width: 100,
                      boxFit: BoxFit.cover,
                      image: (widget.from == "header")
                          ? Constant.session.getData(
                              SessionManager.keyUserImage,
                            )
                          : "",
                    )
                  : Image.file(
                      File(selectedImagePath),
                      width: 100,
                      height: 100,
                      fit: BoxFit.cover,
                    ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: GestureDetector(
              onTap: () async {
                showModalBottomSheet<XFile>(
                  context: context,
                  isScrollControlled: true,
                  shape: DesignConfig.setRoundedBorderSpecific(20, istop: true),
                  backgroundColor: Theme.of(context).cardColor,
                  builder: (BuildContext context) {
                    return Wrap(
                      children: [
                        Padding(
                          padding: EdgeInsetsDirectional.only(
                            start: 20,
                            end: 20,
                            bottom: 20,
                          ),
                          child: Column(
                            children: [
                              getSizedBox(height: 20),
                              Center(
                                child: CustomTextLabel(
                                  jsonKey: selectOptionLabel,
                                  softWrap: true,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium!
                                      .merge(
                                        TextStyle(
                                          color:
                                              context.colors.foregroundPrimary,
                                        ),
                                      ),
                                ),
                              ),
                              getSizedBox(height: 10),
                              Row(
                                children: [
                                  IconButton(
                                    onPressed: () async {
                                      await hasStoragePermissionGiven().then((
                                        value,
                                      ) async {
                                        if (value.isGranted ||
                                            value.isLimited) {
                                          ImagePicker()
                                              .pickImage(
                                                source: ip.ImageSource.gallery,
                                              )
                                              .then((value) {
                                                if (value != null) {
                                                  Navigator.pop(context, value);
                                                }
                                              });
                                        } else if (value.isPermanentlyDenied) {
                                          if (!Constant.session.getBoolData(
                                            SessionManager
                                                .keyPermissionGalleryHidePromptPermanently,
                                          )) {
                                            showModalBottomSheet(
                                              context: context,
                                              builder: (context) {
                                                return Wrap(
                                                  children: [
                                                    PermissionHandlerBottomSheet(
                                                      titleJsonKey:
                                                          storagePermissionTitleLabel,
                                                      messageJsonKey:
                                                          storagePermissionMessageLabel,
                                                      sessionKeyForAskNeverShowAgain:
                                                          SessionManager
                                                              .keyPermissionGalleryHidePromptPermanently,
                                                    ),
                                                  ],
                                                );
                                              },
                                            );
                                          }
                                        }
                                      });
                                    },
                                    icon: Icon(Icons.image_rounded, size: 50),
                                    splashColor:
                                        context.colors.brandBackgroundDefault,
                                    splashRadius: 50,
                                    color: context.colors.foregroundTertiary,
                                    tooltip: getTranslatedValue(
                                      context,
                                      galleryLabel,
                                    ),
                                  ),
                                  getSizedBox(width: 10),
                                  IconButton(
                                    onPressed: () async {
                                      await hasCameraPermissionGiven(
                                        context,
                                      ).then((value) async {
                                        if (Platform.isAndroid) {
                                          if (value.isGranted) {
                                            ImagePicker()
                                                .pickImage(
                                                  source: ip.ImageSource.camera,
                                                  preferredCameraDevice:
                                                      CameraDevice.front,
                                                  maxHeight: 512,
                                                  maxWidth: 512,
                                                )
                                                .then((value) {
                                                  if (value != null) {
                                                    Navigator.pop(
                                                      context,
                                                      value,
                                                    );
                                                  }
                                                });
                                          } else if (value.isDenied) {
                                            await Permission.camera.request();
                                          } else if (value
                                              .isPermanentlyDenied) {
                                            if (!Constant.session.getBoolData(
                                              SessionManager
                                                  .keyPermissionCameraHidePromptPermanently,
                                            )) {
                                              showModalBottomSheet(
                                                context: context,
                                                builder: (context) {
                                                  return Wrap(
                                                    children: [
                                                      PermissionHandlerBottomSheet(
                                                        titleJsonKey:
                                                            cameraPermissionTitleLabel,
                                                        messageJsonKey:
                                                            cameraPermissionMessageLabel,
                                                        sessionKeyForAskNeverShowAgain:
                                                            SessionManager
                                                                .keyPermissionCameraHidePromptPermanently,
                                                      ),
                                                    ],
                                                  );
                                                },
                                              );
                                            }
                                          }
                                        } else if (Platform.isIOS) {
                                          ImagePicker()
                                              .pickImage(
                                                source: ip.ImageSource.camera,
                                                preferredCameraDevice:
                                                    CameraDevice.front,
                                                maxHeight: 512,
                                                maxWidth: 512,
                                              )
                                              .then((value) {
                                                if (value != null) {
                                                  Navigator.pop(context, value);
                                                }
                                              });
                                        }
                                      });
                                    },
                                    icon: Icon(
                                      Icons.camera_alt_rounded,
                                      color: context.colors.foregroundTertiary,
                                      size: 50,
                                    ),
                                    splashColor:
                                        context.colors.brandBackgroundDefault,
                                    splashRadius: 50,
                                    color: context.colors.foregroundTertiary,
                                    tooltip: getTranslatedValue(
                                      context,
                                      takePhotoLabel,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ).then((value) {
                  if (value != null) {
                    cropImage(value.path);
                  }
                });
              },
              child: Container(
                decoration: DesignConfig.boxDecoration(
                  context.colors.brandBackgroundDefault,
                  5,
                ),
                padding: const EdgeInsets.all(5),
                margin: const EdgeInsetsDirectional.only(end: 8, top: 8),
                child: defaultImg(
                  image: AppAssets.editIcon,
                  iconColor: Colors.white,
                  height: 15,
                  width: 15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> cropImage(String filePath) async {
    await ImageCropper()
        .cropImage(
          sourcePath: filePath,
          aspectRatio: CropAspectRatio(ratioX: 1, ratioY: 1),
          compressQuality: 50,
          compressFormat: ImageCompressFormat.png,
          maxHeight: 512,
          maxWidth: 512,
          uiSettings: [
            AndroidUiSettings(
              toolbarColor: Theme.of(context).cardColor,
              toolbarWidgetColor: context.colors.foregroundPrimary,
              initAspectRatio: CropAspectRatioPreset.original,
              lockAspectRatio: true,
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              activeControlsWidgetColor: context.colors.brandBackgroundDefault,
            ),
            IOSUiSettings(
              minimumAspectRatio: 1.0,
              aspectRatioPickerButtonHidden: false,
              aspectRatioLockDimensionSwapEnabled: true,
              aspectRatioLockEnabled: true,
              resetAspectRatioEnabled: true,
            ),
          ],
        )
        .then((croppedFile) {
          if (croppedFile != null) {
            selectedImagePath = croppedFile.path;
            setState(() {});
          }
        });
  }

  @override
  void dispose() {
    editUserNameTextEditingController.dispose();
    editEmailTextEditingController.dispose();
    editMobileTextEditingController.dispose();
    super.dispose();
  }
}
