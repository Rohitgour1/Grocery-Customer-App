import 'package:project/helper/utils/generalImports.dart';

class MidtransPaymentScreen extends StatefulWidget {
  final String paymentUrl;

  const MidtransPaymentScreen({Key? key, required this.paymentUrl})
    : super(key: key);

  @override
  State<MidtransPaymentScreen> createState() => _MidtransPaymentScreenState();
}

class _MidtransPaymentScreenState extends State<MidtransPaymentScreen> {
  DateTime? currentBackPressTime;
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
            return NavigationDecision.navigate;
          },
          onUrlChange: (request) {
            if (request.url != null && !_hasNavigated) {
              Map<String, dynamic> queryParams = extractQueryParameters(
                request.url!,
              );
              if (queryParams.keys.contains("status_code") && mounted) {
                _hasNavigated = true;
                Navigator.pop(context, queryParams["status_code"].toString());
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
