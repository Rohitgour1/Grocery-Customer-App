import 'package:project/helper/utils/generalImports.dart';

class PayPalPaymentScreen extends StatefulWidget {
  final String paymentUrl;

  const PayPalPaymentScreen({Key? key, required this.paymentUrl})
    : super(key: key);

  @override
  State<PayPalPaymentScreen> createState() => _PayPalPaymentScreenState();
}

class _PayPalPaymentScreenState extends State<PayPalPaymentScreen> {
  DateTime? currentBackPressTime;

  /// Guards both pop paths below. They can each fire for the same redirect, and
  /// a second pop would take the checkout screen down with it.
  bool _hasNavigated = false;

  /// Built once, in [didChangeDependencies] rather than in [build]. See
  /// [CashfreePaymentScreen] for why: a controller made inside `build` reloads
  /// the gateway from its start url on every rebuild, and opening the keyboard
  /// is a rebuild.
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
          onPageStarted: (String url) {},
          onPageFinished: (String url) {},
          onWebResourceError: (WebResourceError error) {},
          onNavigationRequest: (NavigationRequest request) {
            if (request.url.startsWith(Constant.baseUrl) && !_hasNavigated) {
              String redirectUrl = request.url.split("?")[0];
              String paymentStatus = redirectUrl.split("/").last;
              if (paymentStatus.toLowerCase() == "success" && mounted) {
                _hasNavigated = true;
                Navigator.pop(context, true);
                return NavigationDecision.navigate;
              } else if (paymentStatus.toLowerCase() == "fail" && mounted) {
                _hasNavigated = true;
                Navigator.pop(context, false);
                return NavigationDecision.navigate;
              }
            }
            return NavigationDecision.navigate;
          },
          onUrlChange: (request) {
            if (request.url != null && !_hasNavigated) {
              if (request.url!.startsWith(Constant.baseUrl)) {
                String redirectUrl = request.url!.split("?")[0];
                String paymentStatus = redirectUrl.split("/").last;
                if ((paymentStatus.toLowerCase() == "pending" ||
                        paymentStatus.toLowerCase() == "fail" ||
                        paymentStatus.toLowerCase() == "success") &&
                    mounted) {
                  _hasNavigated = true;
                  Navigator.pop(context, paymentStatus.toLowerCase());
                }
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
            Navigator.pop(context, {"paymentStatus": "Failed"});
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
              Navigator.pop(context, {"paymentStatus": "Failed"});
            }
          },
        ),
        body: _controller == null
            ? const SizedBox.shrink()
            : WebViewWidget(controller: _controller!),
      ),
    );
  }
}
