import 'package:project/helper/utils/generalImports.dart';

/// Reads the admin's payment configuration.
///
/// Thin on purpose — it exists so the cubit has something to inject and does
/// not reach for an api function directly. The [BuildContext] is passed through
/// rather than designed away: `sendApiRequest` needs one for the 401 handler,
/// and unpicking that belongs to its own change, not this one.
class PaymentMethodsRepository {
  const PaymentMethodsRepository();

  /// Returns the parsed settings.
  ///
  /// The endpoint answers with its `data` block base64-encoded, so it is
  /// decoded back into the map before parsing. Throws on a non-`1` status with
  /// the server's own message, which is the one real fix in this port: the
  /// provider showed its stale `message` field here instead, so a failed load
  /// reported whatever error happened last.
  Future<PaymentMethods> getPaymentMethods({
    required BuildContext context,
  }) async {
    final Map<String, dynamic> response = await getPaymentMethodsSettingsApi(
      context: context,
      params: <String, dynamic>{},
    );

    if (response[ApiAndParams.status].toString() != "1") {
      throw Exception(response[ApiAndParams.message]?.toString() ?? "");
    }

    final String decoded = utf8.decode(
      base64.decode(response[ApiAndParams.data].toString()),
    );
    response[ApiAndParams.data] = json.decode(decoded) as Map<String, dynamic>;

    return PaymentMethods.fromJson(response);
  }
}
