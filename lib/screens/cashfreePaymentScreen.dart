import 'package:project/helper/utils/generalImports.dart';

class CashfreePaymentScreen extends StatefulWidget {
  final String paymentUrl;

  const CashfreePaymentScreen({Key? key, required this.paymentUrl})
    : super(key: key);

  @override
  State<CashfreePaymentScreen> createState() => _CashfreePaymentScreenState();
}

class _CashfreePaymentScreenState extends State<CashfreePaymentScreen> {
  DateTime? currentBackPressTime;
  bool _hasNavigated = false;

  /// Built once, in [didChangeDependencies] rather than in [build].
  ///
  /// It used to be constructed inline in `build()`, so every rebuild made a new
  /// controller and re-ran `loadRequest` — reloading the gateway from its start
  /// url and discarding the session in progress. Opening the keyboard is enough
  /// to cause that rebuild, so any gateway asking the user to type (an OTP, a
  /// card number) lost its session mid-payment and answered with its own error
  /// page. Gateways needing only taps never showed the fault.
  ///
  /// Here and not [initState] because the background colour reads [Theme].
  WebViewController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Theme.of(context).scaffoldBackgroundColor)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            // Update loading bar.
          },
          onPageStarted: (String url) {
            // Temporary. The screen only leaves when a url carries a `status`
            // query parameter, and a live run ended up browsing the storefront
            // inside the webview instead — so the return leg is arriving as
            // something this delegate does not recognise. Printing every
            // navigation is what will name it. Remove once the return url is
            // settled.
            if (kDebugMode) debugPrint("cashfree page: $url");
          },
          onPageFinished: (String url) {},
          onWebResourceError: (WebResourceError error) {},
          onNavigationRequest: (NavigationRequest request) {
            return NavigationDecision.navigate;
          },
          onUrlChange: (request) {
            if (kDebugMode) debugPrint("cashfree url: ${request.url}");
            if (request.url != null && !_hasNavigated) {
              Map<String, dynamic> queryParams = extractQueryParameters(
                request.url!,
              );
              if (queryParams.keys.contains("status") && mounted) {
                _hasNavigated = true;
                Navigator.pop(context, queryParams["status"].toString());
              }
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.paymentUrl.toString()));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          return;
        } else {
          DateTime now = DateTime.now();
          if (currentBackPressTime == null ||
              now.difference(currentBackPressTime!) >
                  const Duration(seconds: 2)) {
            currentBackPressTime = now;
            showMessage(
              context,
              getTranslatedValue(context, noBackDuringPaymentMessageLabel),
              MessageType.warning,
            );
            return;
          } else {
            Navigator.pop(context, "PAYMENT_CANCELLED");
          }
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: getAppBar(
          context: context,
          title: CustomTextLabel(
            jsonKey: appNameLabel,
            softWrap: true,
            style: TextStyle(color: context.colors.foregroundPrimary),
          ),
          showBackButton: true,
          onTap: () {
            DateTime now = DateTime.now();
            if (currentBackPressTime == null ||
                now.difference(currentBackPressTime!) >
                    const Duration(seconds: 2)) {
              currentBackPressTime = now;
              showMessage(
                context,
                getTranslatedValue(context, noBackDuringPaymentMessageLabel),
                MessageType.warning,
              );
              return;
            } else {
              Navigator.pop(context, "PAYMENT_CANCELLED");
            }
          },
        ),
        body: _controller == null
            ? const SizedBox.shrink()
            : WebViewWidget(controller: _controller!),
      ),
    );
  }

  Map<String, dynamic> extractQueryParameters(String url) {
    final uri = Uri.parse(url);
    return uri.queryParameters;
  }
}
