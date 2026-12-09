import 'package:project/helper/utils/generalImports.dart';

enum CurrentOrderState { initial, loading, silentLoading, loaded, error }

class CurrentOrderProvider extends ChangeNotifier {
  CurrentOrderState currentOrderState = CurrentOrderState.initial;
  String message = '';

  void setInitialOrder({bool notify = true}) {
    currentOrderState = CurrentOrderState.loaded;
    if (notify) {
      notifyListeners();
    }
  }

  Future getCurrentOrder({
    required Map<String, String> params,
    required BuildContext context,
  }) async {
    if (currentOrderState == CurrentOrderState.loaded) {
      currentOrderState = CurrentOrderState.silentLoading;
      notifyListeners();
    } else {
      currentOrderState = CurrentOrderState.loading;
      notifyListeners();
    }

    try {
      Map<String, dynamic> getCurrentOrder = await fetchOrders(
        context: context,
        params: params,
      );
      if (getCurrentOrder[ApiAndParams.status].toString() == "1") {
        currentOrderState = CurrentOrderState.loaded;
        notifyListeners();
        return Order.fromJson(getCurrentOrder[ApiAndParams.data][0]);
      } else {
        message = getCurrentOrder[ApiAndParams.message]?.toString() ??
            getCurrentOrder["message"]?.toString() ??
            "";
        if (context.mounted && message.isNotEmpty) {
          showMessage(
            context,
            message,
            MessageType.warning,
          );
        }
        currentOrderState = CurrentOrderState.loaded;
        notifyListeners();
        return null;
      }
    } catch (e) {
      message = e.toString();
      currentOrderState = CurrentOrderState.error;
      if (context.mounted) {
        showMessage(context, message, MessageType.warning);
      }
      notifyListeners();
      return null;
    }
  }
}
