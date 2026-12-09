import 'package:project/helper/utils/generalImports.dart';

class PhonePePaymentScreen extends StatefulWidget {
  final String paymentUrl;

  const PhonePePaymentScreen({Key? key, required this.paymentUrl})
    : super(key: key);

  @override
  State<PhonePePaymentScreen> createState() => _PhonePePaymentScreenState();
}

class _PhonePePaymentScreenState extends State<PhonePePaymentScreen> {
  DateTime? currentBackPressTime;
  bool _hasNavigated = false;

  /// Built once, in [didChangeDependencies] rather than in [build]. See
  /// [CashfreePaymentScreen] for why: a controller made inside `build` reloads
  /// the gateway from its start url on every rebuild, and opening the keyboard
  /// is a rebuild. PhonePe's simulator never showed the fault because it is
  /// driven by taps alone.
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
            return NavigationDecision.navigate;
          },
          onUrlChange: (request) {
            if (request.url != null && !_hasNavigated) {
              Map<String, dynamic> queryParams = extractQueryParameters(
                request.url!,
              );
              debugPrint(
                "status-code:${queryParams["status"]}--$queryParams--${request.url}",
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
