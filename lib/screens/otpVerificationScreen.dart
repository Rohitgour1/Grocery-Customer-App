import 'package:project/helper/utils/generalImports.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String otpVerificationId;
  final String phoneNumber;
  final FirebaseAuth firebaseAuth;
  final CountryCode selectedCountryCode;
  final String? from;

  /// "phone" (default) or "email" — drives the subtitle + verify path.
  final String channel;

  /// For the email channel: the address the OTP was sent to (subtitle + verify).
  final String? destination;

  /// Register-completion data. When [from] is "mobile_register" this screen
  /// calls registerAccountApi after the phone OTP is verified. Null for the
  /// login flow (which decides login-vs-register itself).
  final Map<String, String>? registerParams;

  /// Optional profile image to attach to registerAccountApi.
  final String imagePath;

  /// Files picked for file-type custom fields, keyed by their multipart part
  /// name (`custom_field_file_<id>`). The matching non-file values ride along
  /// inside [registerParams] as `custom_field_values`.
  final Map<String, String> customFieldFiles;

  const OtpVerificationScreen({
    Key? key,
    required this.otpVerificationId,
    required this.phoneNumber,
    required this.firebaseAuth,
    required this.selectedCountryCode,
    this.from,
    this.channel = "phone",
    this.destination,
    this.registerParams,
    this.imagePath = "",
    this.customFieldFiles = const {},
  }) : super(key: key);

  @override
  State<OtpVerificationScreen> createState() => _LoginAccountState();
}

class _LoginAccountState extends State<OtpVerificationScreen> {
  int otpLength = 6;
  bool isLoading = false;
  String resendOtpVerificationId = "";
  int? forceResendingToken;

  /// Create Controller
  final pinController = TextEditingController();

  static const _duration = Duration(minutes: 1, seconds: 00);
  Timer? _timer;
  Duration _remaining = _duration;

  void startTimer() {
    _remaining = _duration;
    _timer = Timer.periodic(Duration(seconds: 1), (_) {
      setState(() {
        if (_remaining.inSeconds > 0) {
          _remaining = _remaining - Duration(seconds: 1);
        } else {
          _timer?.cancel();
        }
      });
    });
  }

  @override
  void initState() {
    // TODO REMOVE DEMO OTP FROM HERE
    Future.delayed(Duration.zero).then((value) {
      if (mounted) {
        startTimer();
        if (widget.phoneNumber == "9876543210") {
          pinController.setText("123456");
        }
      }
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    // Figma: the hero sits in a fixed 265h slot (node 256:3822).
    const double imageHeight = 300;
    return Scaffold(
      backgroundColor: Theme.of(context).cardColor,
      // Keyboard overlays the sheet instead of shoving it up.
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          PositionedDirectional(
            top: 0,
            start: 0,
            end: 0,
            // Figma: art 290 wide (74% of the 390 frame) pinned 20 from the
            // top; it runs past 265 and is clipped by the sheet below.
            child: SizedBox(
              height: imageHeight,
              child: ClipRect(
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.topCenter,
                  children: [
                    Positioned(
                      top: 50,
                      child: SvgPicture.asset(
                        Constant.themedSvg(context, AppAssets.verificationHero),
                        width: context.width * 1.04,
                        colorMapper: context.colors.svgMapper,
                        errorBuilder: (_, __, ___) => SvgPicture.asset(
                          Constant.themedSvgFallback(
                            AppAssets.verificationHero,
                          ),
                          width: context.width * 1.04,
                          colorMapper: context.colors.svgMapper,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // White sheet background — fills from under the image to the bottom;
          // its rounded top corners overlap the image so the cut shows (Figma).
          PositionedDirectional(
            top: imageHeight - 28,
            start: 0,
            end: 0,
            bottom: 0,
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 56,
                    offset: const Offset(0, -12),
                  ),
                ],
              ),
            ),
          ),
          // Sheet content — sized to its content (no forced height → no
          // overflow), pinned to the top of the sheet.
          PositionedDirectional(
            top: imageHeight - 28,
            start: 0,
            end: 0,
            child: otpWidgets(),
          ),
        ],
      ),
    );
  }

  Widget resendOtpWidget() {
    return Center(
      child: RichText(
        textAlign: TextAlign.center,
        text: TextSpan(
          style: AppTypography.labelLargeProminent.copyWith(
            color: context.colors.foregroundPrimary,
          ),
          text: (_timer != null && _timer!.isActive)
              ? "${getTranslatedValue(context, autoResendInLabel)} "
              : "",
          children: <TextSpan>[
            TextSpan(
              text: _timer != null && _timer!.isActive
                  ? '${_remaining.inMinutes.toString().padLeft(2, '0')}:${(_remaining.inSeconds % 60).toString().padLeft(2, '0')}'
                  : getTranslatedValue(context, resendOtpLabel),
              style: AppTypography.titleSmall.copyWith(
                color: context.colors.brandBackgroundDefault,
                decoration: TextDecoration.underline,
                decorationColor: context.colors.brandBackgroundDefault,
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool get _isEmailRegister => widget.from == "email_register";
  bool get _isPhoneRegister => widget.from == "mobile_register";

  // Email register: verify the code, then the provider sets the session and
  // routes home on success.
  Future<void> _verifyEmailRegister() async {
    setState(() => isLoading = true);
    await context
        .read<UserProfileProvider>()
        .verifyRegisteredEmailProvider(
          context: context,
          params: {
            ApiAndParams.email: widget.destination ?? "",
            ApiAndParams.code: pinController.text,
          },
          from: "otp_register",
        )
        .then((ok) {
          if (!ok && mounted) setState(() => isLoading = false);
        });
  }

  // Phone register: verify the phone OTP, then registerAccountApi creates the
  // account (it sets the session + routes home on success).
  Future<void> _verifyPhoneRegister() async {
    final userProfileProvider = context.read<UserProfileProvider>();
    if (context
            .read<AppSettingsProvider>()
            .settingsData!
            .firebaseAuthentication ==
        "1") {
      setState(() => isLoading = true);
      final credential = PhoneAuthProvider.credential(
        verificationId: resendOtpVerificationId.isNotEmpty
            ? resendOtpVerificationId
            : widget.otpVerificationId,
        smsCode: pinController.text,
      );
      widget.firebaseAuth
          .signInWithCredential(credential)
          .then((_) {
            userProfileProvider
                .registerAccountApi(
                  context: context,
                  params: widget.registerParams ?? {},
                  selectedImagePath: widget.imagePath,
                  customFieldFiles: widget.customFieldFiles,
                )
                .then((value) {
                  if (value != "1" && mounted) {
                    setState(() => isLoading = false);
                  }
                })
                .catchError((Object e) {
                  if (mounted) setState(() => isLoading = false);
                });
          })
          .catchError((e) {
            showMessage(
              context,
              getTranslatedValue(context, enterValidOtpLabel),
              MessageType.warning,
            );
            if (mounted) setState(() => isLoading = false);
          });
    } else if (Constant.customSmsGatewayOtpBased == "1") {
      setState(() => isLoading = true);
      await userProfileProvider
          .verifyUserProvider(
            context: context,
            params: {
              ApiAndParams.otp: pinController.text,
              ApiAndParams.phone: widget.phoneNumber,
              ApiAndParams.countryCode: widget.selectedCountryCode.dialCode
                  .toString(),
            },
          )
          .then((value) {
            if (value["status"].toString() == "1" &&
                value["message"] == "otp_valid_but_user_not_found") {
              userProfileProvider
                  .registerAccountApi(
                    context: context,
                    params: widget.registerParams ?? {},
                    selectedImagePath: widget.imagePath,
                    customFieldFiles: widget.customFieldFiles,
                  )
                  .then((value) {
                    if (value != "1" && mounted) {
                      setState(() => isLoading = false);
                    }
                  })
                  .catchError((Object e) {
                    if (mounted) setState(() => isLoading = false);
                  });
            } else {
              showMessage(context, value["message"], MessageType.warning);
              if (mounted) setState(() => isLoading = false);
            }
          });
    }
  }

  verifyOtp() async {
    // Register flows complete the account here instead of the login decision.
    if (_isEmailRegister) {
      _verifyEmailRegister();
      return;
    }
    if (_isPhoneRegister) {
      _verifyPhoneRegister();
      return;
    }
    if (context
            .read<AppSettingsProvider>()
            .settingsData!
            .firebaseAuthentication ==
        "1") {
      isLoading = true;
      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: resendOtpVerificationId.isNotEmpty
            ? resendOtpVerificationId
            : widget.otpVerificationId,
        smsCode: pinController.text,
      );

      widget.firebaseAuth
          .signInWithCredential(credential)
          .then((value) {
            User? user = value.user;
            backendApiProcess(user);
          })
          .catchError((e) {
            showMessage(
              context,
              getTranslatedValue(context, enterValidOtpLabel),
              MessageType.warning,
            );
            setState(() {
              isLoading = false;
            });
          });
    } else if (Constant.customSmsGatewayOtpBased == "1") {
      await context
          .read<UserProfileProvider>()
          .verifyUserProvider(
            context: context,
            params: {
              ApiAndParams.otp: pinController.text,
              ApiAndParams.phone: widget.phoneNumber,
              ApiAndParams.countryCode: widget.selectedCountryCode.dialCode
                  .toString(),
            },
          )
          .then((value) async {
            // customSMSBackendApiProcess();
            if (value[ApiAndParams.status].toString() == "1") {
              if (value[ApiAndParams.message].toString() ==
                  "otp_valid_but_user_invalid") {
                // OTP is valid but user doesn't exist, go to register screen
                Map<String, String> params = {
                  ApiAndParams.id: widget.phoneNumber,
                  ApiAndParams.type: "phone",
                  ApiAndParams.name: "",
                  ApiAndParams.email: "",
                  ApiAndParams.countryCode:
                      widget.selectedCountryCode.dialCode
                          ?.replaceAll("+", "")
                          .toString() ??
                      "",
                  ApiAndParams.mobile: widget.phoneNumber,
                  ApiAndParams.platform: Platform.isAndroid ? "android" : "ios",
                  ApiAndParams.fcmToken: Constant.session.getData(
                    SessionManager.keyFCMToken,
                  ),
                  ApiAndParams.initialCountryCode:
                      widget.selectedCountryCode.code!,
                };
                Navigator.of(context).pushReplacementNamed(
                  editProfileScreen,
                  arguments: [widget.from ?? "register", params],
                );
              } else if (value[ApiAndParams.data] != null) {
                // OTP is valid and user exists, set session and go to home
                await context.read<UserProfileProvider>().setUserDataInSession(
                  value,
                  context,
                );

                if (widget.from == "add_to_cart") {
                  mergeGuestCartIntoAccount(context).then((value) {
                    Navigator.pop(context);
                    Navigator.pop(context);
                  });
                } else {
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

                await context.read<CartProvider>().getCartListProvider(
                  context: context,
                );
              } else {
                // Status is 1 but no data, go to register screen
                Map<String, String> params = {
                  ApiAndParams.id: widget.phoneNumber,
                  ApiAndParams.type: "phone",
                  ApiAndParams.name: "",
                  ApiAndParams.email: "",
                  ApiAndParams.countryCode:
                      widget.selectedCountryCode.dialCode
                          ?.replaceAll("+", "")
                          .toString() ??
                      "",
                  ApiAndParams.mobile: widget.phoneNumber,
                  ApiAndParams.platform: Platform.isAndroid ? "android" : "ios",
                  ApiAndParams.fcmToken: Constant.session.getData(
                    SessionManager.keyFCMToken,
                  ),
                  ApiAndParams.initialCountryCode:
                      widget.selectedCountryCode.code!,
                };
                Navigator.of(context).pushReplacementNamed(
                  editProfileScreen,
                  arguments: [widget.from ?? "register", params],
                );
              }
            } else {
              // OTP verification failed
              showMessage(
                context,
                getTranslatedValue(
                  context,
                  value[ApiAndParams.message]?.toString() ?? enterValidOtpLabel,
                ),
                MessageType.warning,
              );
              isLoading = false;
            }
          });
    }
    setState(() {});
  }

  otpWidgets() {
    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: 20,
        end: 20,
        top: 24,
        bottom: 24,
      ),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .start,
        children: [
          CustomTextLabel(
            jsonKey: verificationLabel,
            style: AppTypography.headlineLarge.copyWith(
              color: context.colors.foregroundPrimary,
            ),
          ),
          const SizedBox(height: 8),
          RichText(
            text: TextSpan(
              style: AppTypography.bodyMedium.copyWith(
                color: context.colors.foregroundTertiary,
              ),
              text:
                  "${getTranslatedValue(context, widget.channel == "email" ? otpSentToEmailLabel : otpSentToMobileLabel)} ",
              children: [
                TextSpan(
                  text: widget.channel == "email"
                      ? (widget.destination ?? "")
                      : "${widget.selectedCountryCode} ${widget.phoneNumber}",
                  style: AppTypography.titleSmall.copyWith(
                    color: context.colors.brandBackgroundDefault,
                    decoration: TextDecoration.underline,
                    decorationColor: context.colors.brandBackgroundDefault,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          otpPinWidget(
            context: context,
            pinController: pinController,
            onCompleted: verifyOtp,
          ),
          const SizedBox(height: 30),
          // Enable only once all 6 digits are entered.
          ListenableBuilder(
            listenable: pinController,
            builder: (context, _) => darkBtnWidget(
              context,
              width: double.infinity,
              enabled: pinController.text.length == 6,
              title: getTranslatedValue(context, autoVerifyLabel),
              callback: () {
                verifyOtp();
              },
            ),
          ),
          // Email register has no resend (no resend-mail endpoint); phone
          // resend just re-sends the OTP.
          if (widget.channel != "email") ...[
            const SizedBox(height: 24),
            GestureDetector(
              onTap: _timer != null && _timer!.isActive
                  ? null
                  : () {
                      startTimer();
                      if (Constant.customSmsGatewayOtpBased == "1") {
                        context
                            .read<UserProfileProvider>()
                            .sendCustomOTPSmsProvider(
                              context: context,
                              params: {
                                ApiAndParams.phone:
                                    "${widget.selectedCountryCode.dialCode}${widget.phoneNumber}",
                              },
                            )
                            .then((value) {
                              if (value[ApiAndParams.status].toString() ==
                                  "1") {
                                if (_isPhoneRegister) {
                                  // Register resend → OTP already re-sent; keep
                                  // the user on this screen.
                                } else if (value.containKey(
                                  ApiAndParams.data,
                                )) {
                                  backendApiProcess(null);
                                } else {
                                  Map<String, String> params = {
                                    ApiAndParams.id: widget.phoneNumber,
                                    ApiAndParams.type: "phone",
                                    ApiAndParams.name: "",
                                    ApiAndParams.email: "",
                                    ApiAndParams.countryCode:
                                        widget.selectedCountryCode.dialCode
                                            ?.replaceAll("+", "")
                                            .toString() ??
                                        "",
                                    ApiAndParams.mobile: widget.phoneNumber,
                                    ApiAndParams.type: "phone",
                                    ApiAndParams.platform: Platform.isAndroid
                                        ? "android"
                                        : "ios",
                                    ApiAndParams.fcmToken: Constant.session
                                        .getData(SessionManager.keyFCMToken),
                                    ApiAndParams.initialCountryCode:
                                        widget.selectedCountryCode.code!,
                                  };

                                  Navigator.of(context).pushReplacementNamed(
                                    editProfileScreen,
                                    arguments: [
                                      widget.from ?? "register",
                                      params,
                                    ],
                                  );
                                }
                              }
                            });
                      } else if (context
                              .read<AppSettingsProvider>()
                              .settingsData!
                              .firebaseAuthentication ==
                          "1") {
                        firebaseLoginProcess();
                      }
                      setState(() {});
                    },
              child: resendOtpWidget(),
            ),
          ],
          const SizedBox(height: 60),
        ],
      ),
    );
  }

  backendApiProcess(User? user) async {
    if (user != null) {
      Map<String, String> params = {
        ApiAndParams.id: widget.phoneNumber,
        ApiAndParams.type: "phone",
        ApiAndParams.countryCode:
            widget.selectedCountryCode.dialCode
                ?.replaceAll("+", "")
                .toString() ??
            "",
        ApiAndParams.platform: Platform.isAndroid ? "android" : "ios",
        ApiAndParams.fcmToken: Constant.session.getData(
          SessionManager.keyFCMToken,
        ),
        ApiAndParams.phoneAuthType:
            (context
                    .read<AppSettingsProvider>()
                    .settingsData!
                    .phoneAuthPassword ==
                "1")
            ? "phone_auth_password"
            : "phone_auth_otp",
      };

      await context
          .read<UserProfileProvider>()
          .loginApi(context: context, params: params)
          .then((value) async {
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
              Map<String, String> params = {
                ApiAndParams.id: widget.phoneNumber,
                ApiAndParams.type: "phone",
                ApiAndParams.name: user.displayName ?? "",
                ApiAndParams.email: user.email ?? "",
                ApiAndParams.countryCode:
                    widget.selectedCountryCode.dialCode
                        ?.replaceAll("+", "")
                        .toString() ??
                    "",
                ApiAndParams.mobile: user.phoneNumber.toString().replaceAll(
                  widget.selectedCountryCode.dialCode.toString(),
                  "",
                ),
                ApiAndParams.type: "phone",
                ApiAndParams.platform: Platform.isAndroid ? "android" : "ios",
                ApiAndParams.fcmToken: Constant.session.getData(
                  SessionManager.keyFCMToken,
                ),
              };

              Navigator.of(context).pushReplacementNamed(
                editProfileScreen,
                arguments: [widget.from ?? "register", params],
              );
            }
          });
    }
  }

  customSMSBackendApiProcess() async {
    Map<String, String> params = {
      ApiAndParams.id: widget.phoneNumber,
      ApiAndParams.type: "phone",
      ApiAndParams.countryCode:
          widget.selectedCountryCode.dialCode?.replaceAll("+", "").toString() ??
          "",
      ApiAndParams.platform: Platform.isAndroid ? "android" : "ios",
      ApiAndParams.fcmToken: Constant.session.getData(
        SessionManager.keyFCMToken,
      ),
      ApiAndParams.phoneAuthType:
          (context
                  .read<AppSettingsProvider>()
                  .settingsData!
                  .phoneAuthPassword ==
              "1")
          ? "phone_auth_password"
          : "phone_auth_otp",
    };

    await context
        .read<UserProfileProvider>()
        .loginApi(context: context, params: params)
        .then((value) async {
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
            Map<String, String> params = {
              ApiAndParams.id: widget.phoneNumber,
              ApiAndParams.type: "phone",
              ApiAndParams.name: "",
              ApiAndParams.email: "",
              ApiAndParams.countryCode:
                  widget.selectedCountryCode.dialCode
                      ?.replaceAll("+", "")
                      .toString() ??
                  "",
              ApiAndParams.mobile: widget.phoneNumber,
              ApiAndParams.type: "phone",
              ApiAndParams.platform: Platform.isAndroid ? "android" : "ios",
              ApiAndParams.fcmToken: Constant.session.getData(
                SessionManager.keyFCMToken,
              ),
            };

            Navigator.of(context).pushReplacementNamed(
              editProfileScreen,
              arguments: [widget.from ?? "register", params],
            );
          }
        });
  }

  Future checkOtpValidation() async {
    bool checkInternet = await checkInternetConnection();
    String? msg;
    if (checkInternet) {
      if (pinController.text.length == 1) {
        msg = getTranslatedValue(context, enterOtpLabel);
      } else if (pinController.text.length <= otpLength) {
        msg = getTranslatedValue(context, enterValidOtpLabel);
      } else {
        if (isLoading) return;
        setState(() {
          isLoading = true;
        });
        msg = "";
      }
    } else {
      msg = getTranslatedValue(context, checkInternetLabel);
    }
    return msg;
  }

  firebaseLoginProcess() async {
    if (widget.phoneNumber.isNotEmpty) {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber:
            '${widget.selectedCountryCode.dialCode}${widget.phoneNumber}',
        verificationCompleted: (PhoneAuthCredential credential) {
          pinController.setText(credential.smsCode ?? "");
        },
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
          if (mounted) {
            isLoading = false;
            setState(() {});
          }
        },
        codeSent: (String verificationId, int? resendToken) {
          forceResendingToken = resendToken;
          if (mounted) {
            isLoading = false;
            setState(() {
              resendOtpVerificationId = verificationId;
            });
          }
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          if (mounted) {
            isLoading = false;
            setState(() {
              // isLoading = false;
            });
          }
        },
        forceResendingToken: forceResendingToken,
      );
    }
  }

  @override
  void dispose() {
    super.dispose();
    if (_timer != null) {
      _timer!.cancel();
    }
  }
}
