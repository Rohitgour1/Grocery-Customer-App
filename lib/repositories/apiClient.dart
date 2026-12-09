import 'package:dio/dio.dart';
import 'package:project/helper/utils/generalImports.dart';

/// A request the server refused, or a body the app could not read.
///
/// The `http` path this replaces has no equivalent: `sendApiRequest` returns
/// `null` on any non-200 and every caller feeds that straight into
/// `json.decode`, so a 500 surfaces as a `NoSuchMethodError` on null three
/// frames away from the request. Failing here, with the status attached, is the
/// point of the new client.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() =>
      statusCode == null ? message : "HTTP $statusCode — $message";
}

/// The Dio half of the `http` → Dio migration, starting with search.
///
/// Same wire format as `sendApiRequest`: same headers, same
/// form-urlencoded POST body, same absolute-vs-relative url rule. What it adds
/// is the two things a search box needs and `http` cannot give it —
/// a [CancelToken] per request, and a failure that is an exception rather than
/// a null.
///
/// Deliberately not a drop-in replacement for `sendApiRequest`: that one is
/// called from 38 repositories and returns a raw body string. Anything moved
/// onto this client gets a decoded map and has to handle [ApiException].
class ApiClient {
  const ApiClient();

  /// One connection pool for the app. No `baseUrl` — [request] always hands
  /// Dio an absolute url, because a handful of endpoints (`api/…`) sit outside
  /// the `customer/` base the rest share.
  static final Dio _dio = Dio(
    BaseOptions(
      // Decode here rather than letting Dio guess: this API does not always set
      // a JSON content type, and Dio hands back a String when it does not.
      // Parsing one shape is simpler than branching on which one arrived.
      responseType: ResponseType.plain,
      // Every status reaches [request]; 401 and the rest are handled below
      // instead of arriving as a DioException with the body already discarded.
      validateStatus: (_) => true,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );

  /// Session headers, matching `sendApiRequest` exactly.
  static Map<String, String> _headers(String apiName) {
    final String token = Constant.session.getData(SessionManager.keyToken);
    final String languageCode = Constant.session.getData(
      SessionManager.keySelectedLanguageCode,
    );

    final Map<String, String> headers = <String, String>{
      "accept": "application/json",
      "x-access-key": "903361",
    };

    if (token.trim().isNotEmpty) headers["Authorization"] = "Bearer $token";

    // Active multi-module id, so the backend scopes data. Settings is
    // module-agnostic and must not carry it.
    if (apiName != ApiAndParams.apiAppSettings) {
      headers["X-Module-Id"] = Constant.session.getModuleId();
    }

    if (languageCode.trim().isNotEmpty) {
      headers["Content-Language"] = languageCode;
    }

    return headers;
  }

  /// Calls [apiName] and returns the decoded envelope.
  ///
  /// Pass [cancelToken] to make the request abandonable; a cancelled request
  /// rethrows its [DioException] untouched, so callers can tell "the user typed
  /// another character" apart from "the request failed" via
  /// [CancelToken.isCancel].
  ///
  /// Throws [ApiException] on a transport failure, a non-200, or a body that is
  /// not a JSON object.
  Future<Map<String, dynamic>> request({
    required String apiName,
    Map<String, dynamic> params = const <String, dynamic>{},
    bool isPost = false,
    CancelToken? cancelToken,
  }) async {
    final String url = apiName.contains("http")
        ? apiName
        : "${Constant.baseUrl}$apiName";
    final Map<String, String> headers = _headers(apiName);

    late final Response<dynamic> response;
    try {
      response = isPost
          ? await _dio.post<dynamic>(
              url,
              data: params,
              options: Options(
                headers: headers,
                // http.post with a Map body sends form-urlencoded; Dio would
                // send JSON. The backend reads $_POST, so this has to match.
                contentType: Headers.formUrlEncodedContentType,
              ),
              cancelToken: cancelToken,
            )
          : await _dio.get<dynamic>(
              url,
              queryParameters: params,
              options: Options(headers: headers),
              cancelToken: cancelToken,
            );
    } on DioException catch (e) {
      // Cancellation is a normal outcome, not a failure — let it through as
      // itself so the caller can drop it silently.
      if (CancelToken.isCancel(e)) rethrow;
      throw ApiException(e.message ?? "network unreachable");
    }

    if (kDebugMode) {
      debugPrint(
        "===== $apiName (dio) HTTP ${response.statusCode} =====\n"
        "${buildCurlCommand(method: isPost ? "POST" : "GET", url: url, headers: headers, formFields: isPost ? params : null)}",
        wrapWidth: 1024,
      );
      debugPrint("RESPONSE $apiName -> ${response.data}");
    }

    if (response.statusCode == 401) {
      final BuildContext? context = navigatorKey.currentContext;
      if (context != null) Constant.handle401Logout(context);
      throw const ApiException("session expired", statusCode: 401);
    }

    if (response.statusCode != 200) {
      throw ApiException(
        "request failed",
        statusCode: response.statusCode,
      );
    }

    final Object? body = response.data;
    if (body is! String || body.trim().isEmpty || body.trim() == "null") {
      throw const ApiException("empty response body", statusCode: 200);
    }

    final Object? decoded;
    try {
      decoded = json.decode(body);
    } catch (_) {
      throw const ApiException("response was not JSON", statusCode: 200);
    }

    if (decoded is! Map) {
      throw const ApiException("response was not an object", statusCode: 200);
    }
    return Map<String, dynamic>.from(decoded);
  }
}
