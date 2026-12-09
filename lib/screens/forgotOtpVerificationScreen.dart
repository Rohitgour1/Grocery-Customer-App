import 'package:flutter/cupertino.dart';
import 'package:project/helper/utils/generalImports.dart';
import 'package:project/screens/setNewPasswordScreen.dart';

/// Verification step of the forgot-password flow (Figma entry-flow cluster).
/// Collects the OTP, then hands the verified identity to
/// [SetNewPasswordScreen]. Email OTPs are validated by the reset call itself,
/// so this screen only carries the code forward; phone OTPs are verified here
/// (firebase sign-in or the custom SMS gateway) before proceeding.
// ignore: must_be_immutable
class ForgotOtpVerificationScreen extends StatefulWidget {
  /// "email" or "phone".
  final String type;

  // Email flow.
  final String? email;

  // Phone flow.
  final String? mobile;
  final CountryCode? countryCode;
  final String? otpVerificationId;

  /// "firebase" or "twilio" — how the phone OTP was sent.
  final String? otpVerifyMethod;

  const ForgotOtpVerificationScreen({
    Key? key,
    required this.type,
    this.email,
    this.mobile,
    this.countryCode,
    this.otpVerificationId,
    this.otpVerifyMethod,
  }) : super(key: key);

  @override
  State<ForgotOtpVerificationScreen> createState() =>
      _ForgotOtpVerificationScreenState();
}

class _ForgotOtpVerificationScreenState
    extends State<ForgotOtpVerificationScreen> {
  final pinController = TextEditingController();
  bool isLoading = false;
  String resendOtpVerificationId = "";
  int? forceResendingToken;

  static const _duration = Duration(minutes: 1);
  Timer? _timer;
  Duration _remaining = _duration;

  bool get _isPhone => widget.type == "phone";
  bool get _isFirebase => (widget.otpVerifyMethod ?? "firebase") == "firebase";

  @override
  void initState() {
    super.initState();
    if (_isPhone) startTimer();
  }

  void startTimer() {
    _timer?.cancel();
    _remaining = _duration;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_remaining.inSeconds > 0) {
          _remaining = _remaining - const Duration(seconds: 1);
        } else {
          _timer?.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    pinController.dispose();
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
                    jsonKey: verificationLabel,
                    style: AppTypography.headlineMedium.copyWith(
                      color: context.colors.foregroundPrimary,
                    ),
                  ),
                  getSizedBox(height: 4),
                  subtitle(),
                ],
              ),
            ),
            Expanded(child: formContainer()),
          ],
        ),
      ),
    );
  }

  Widget subtitle() {
    final String destination = _isPhone
        ? "${widget.countryCode?.dialCode ?? ''} ${widget.mobile ?? ''}"
        : (widget.email ?? "");
    return RichText(
      text: TextSpan(
        style: AppTypography.bodyMedium.copyWith(
          color: context.colors.foregroundSecondary,
        ),
        text:
            "${getTranslatedValue(context, _isPhone ? otpSentToMobileLabel : otpSentToEmailLabel)} ",
        children: [
          TextSpan(
            text: destination,
            style: AppTypography.titleSmall.copyWith(
              color: context.colors.brandBackgroundDefault,
            ),
          ),
        ],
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
            otpPinWidget(
              context: context,
              pinController: pinController,
              onCompleted: verifyOtp,
            ),
            getSizedBox(height: 16),
            submitBtn(),
            if (_isPhone) ...[
              getSizedBox(height: 24),
              Center(
                child: GestureDetector(
                  onTap: (_timer != null && _timer!.isActive)
                      ? null
                      : resendOtp,
                  child: resendWidget(),
                ),
              ),
            ],
          ],
        ),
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
            listenable: pinController,
            builder: (context, _) => darkBtnWidget(
              context,
              width: double.infinity,
              height: 52,
              borderRadius: 16,
              enabled: pinController.text.length == 6,
              title: getTranslatedValue(context, verifyLabel),
              callback: verifyOtp,
            ),
          );
  }

  Widget resendWidget() {
    final bool active = _timer != null && _timer!.isActive;
    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        style: AppTypography.labelLargeProminent.copyWith(
          color: context.colors.foregroundSecondary,
        ),
        text: active
            ? "${getTranslatedValue(context, autoResendInLabel)} "
            : "",
        children: [
          TextSpan(
            text: active
                ? '${_remaining.inMinutes.toString().padLeft(2, '0')}:${(_remaining.inSeconds % 60).toString().padLeft(2, '0')}'
                : getTranslatedValue(context, resendOtpLabel),
            style: AppTypography.titleSmall.copyWith(
              color: context.colors.brandBackgroundDefault,
              decoration: active ? null : TextDecoration.underline,
              decorationColor: context.colors.brandBackgroundDefault,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> verifyOtp() async {
    if (pinController.text.length != 6) {
      showMessage(
        context,
        getTranslatedValue(context, enterValidOtpLabel),
        MessageType.warning,
      );
      return;
    }
    if (!await checkInternetConnection()) {
      showMessage(
        context,
        getTranslatedValue(context, checkInternetLabel),
        MessageType.warning,
      );
      return;
    }

    // Email: no standalone verify endpoint — the reset call validates the OTP.
    // Carry email + code to the set-password step.
    if (!_isPhone) {
      _goToSetPassword();
      return;
    }

    setState(() => isLoading = true);

    if (_isFirebase) {
      final credential = PhoneAuthProvider.credential(
        verificationId: resendOtpVerificationId.isNotEmpty
            ? resendOtpVerificationId
            : (widget.otpVerificationId ?? ""),
        smsCode: pinController.text,
      );
      FirebaseAuth.instance
          .signInWithCredential(credential)
          .then((_) {
            if (!mounted) return;
            setState(() => isLoading = false);
            _goToSetPassword();
          })
          .catchError((e) {
            if (!mounted) return;
            setState(() => isLoading = false);
            showMessage(
              context,
              getTranslatedValue(context, enterValidOtpLabel),
              MessageType.warning,
            );
          });
    } else {
      // Custom SMS gateway (twilio).
      await context
          .read<UserProfileProvider>()
          .verifyUserProvider(
            context: context,
            params: {
              ApiAndParams.otp: pinController.text,
              ApiAndParams.phone: widget.mobile ?? "",
              ApiAndParams.countryCode:
                  widget.countryCode?.dialCode.toString() ?? "",
            },
          )
          .then((value) {
            if (!mounted) return;
            setState(() => isLoading = false);
            if (value[ApiAndParams.status].toString() == "1") {
              _goToSetPassword();
            } else {
              showMessage(
                context,
                getTranslatedValue(context, enterValidOtpLabel),
                MessageType.warning,
              );
            }
          });
    }
  }

  void _goToSetPassword() {
    Navigator.of(context).push(
      CupertinoPageRoute(
        builder: (_) => SetNewPasswordScreen(
          type: widget.type,
          email: widget.email,
          otp: pinController.text,
          mobile: widget.mobile,
          countryCode: widget.countryCode,
          otpVerifyMethod: widget.otpVerifyMethod,
        ),
      ),
    );
  }

  Future<void> resendOtp() async {
    startTimer();
    if (_isFirebase) {
      await FirebaseAuth.instance.verifyPhoneNumber(
        timeout: const Duration(minutes: 1, seconds: 30),
        phoneNumber: '${widget.countryCode?.dialCode}${widget.mobile}',
        verificationCompleted: (PhoneAuthCredential credential) {},
        verificationFailed: (FirebaseAuthException e) {
          if (mounted)
            showMessage(context, e.message ?? "", MessageType.warning);
        },
        codeSent: (String verificationId, int? resendToken) {
          if (!mounted) return;
          setState(() {
            forceResendingToken = resendToken;
            resendOtpVerificationId = verificationId;
          });
        },
        codeAutoRetrievalTimeout: (String verificationId) {},
        forceResendingToken: forceResendingToken,
      );
    } else {
      context.read<UserProfileProvider>().sendCustomOTPSmsProvider(
        context: context,
        params: {
          ApiAndParams.phone: "${widget.countryCode?.dialCode}${widget.mobile}",
        },
      );
    }
  }
}
