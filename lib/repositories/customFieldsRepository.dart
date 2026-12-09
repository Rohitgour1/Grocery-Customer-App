import 'package:project/helper/utils/generalImports.dart';

/// `GET custom_fields?module=customer|product` — the admin-defined field
/// definitions for one module. Values live on the record itself; this only
/// describes how to render and validate them.
///
/// A class rather than the top-level function every other repository here uses,
/// because [GetCustomFieldsCubit] takes it by constructor and because the cache
/// below needs somewhere to live that is not the cubit: each consumer builds
/// its own cubit, so a per-cubit cache would refetch on every screen.
class CustomFieldsRepository {
  /// Definitions change only when an admin edits them, so they are fetched once
  /// per app run and reused by the register form, the edit-profile form and
  /// every product detail screen.
  ///
  /// Static so it survives the short-lived cubits that read it. Only settled
  /// answers land here — a transport failure is left out so the next screen
  /// retries rather than inheriting an empty list for the whole run.
  ///
  /// Keyed by [_cacheKey], not by module name: `product` definitions are scoped
  /// to the active multi-module, and that switches mid-session.
  static final Map<String, List<CustomField>> _cache = {};

  /// Keys with a request already in flight, so two widgets mounting in the same
  /// frame await one call instead of racing.
  static final Map<String, Future<List<CustomField>>> _inFlight = {};

  /// Definitions the server scopes by the `X-Module-Id` header. `customer` is
  /// not one of them — verified against the live API, which returns the same
  /// rows whatever the header says — so its answers are shared across modules
  /// rather than refetched on every switch.
  static const Set<String> _moduleScoped = <String>{"product"};

  /// Cache key for [module]: the module name, plus the active multi-module id
  /// for the definitions the backend scopes by it.
  static String _cacheKey(String module) => _moduleScoped.contains(module)
      ? "$module|${Constant.session.getModuleId()}"
      : module;

  /// Definitions for [module], from cache when they were already fetched.
  ///
  /// Throws on a transport or decode failure; the caller decides what a failed
  /// fetch looks like. A server that answers but reports no fields is not a
  /// failure — see [_fetch].
  Future<List<CustomField>> getCustomFields({
    required String module,
    bool forceRefresh = false,
  }) {
    final String key = _cacheKey(module);

    if (!forceRefresh) {
      final List<CustomField>? cached = _cache[key];
      if (cached != null) return Future<List<CustomField>>.value(cached);

      final Future<List<CustomField>>? pending = _inFlight[key];
      if (pending != null) return pending;
    }

    final Future<List<CustomField>> request = _fetch(module, key);
    _inFlight[key] = request;
    return request.whenComplete(() => _inFlight.remove(key));
  }

  /// Drops every cached module. Call after an admin-side change; nothing in the
  /// app does today, since definitions cannot change mid-session.
  static void invalidate() => _cache.clear();

  Future<List<CustomField>> _fetch(String module, String cacheKey) async {
    final dynamic response = await sendApiRequest(
      // Absolute, because `sendApiRequest` prefixes `Constant.baseUrl`
      // (`…/customer/`) to anything that is not already a url, and this
      // endpoint sits under `…/api/`.
      apiName: "${Constant.hostUrl}${ApiAndParams.apiCustomFields}",
      params: {
        ApiAndParams.module: module,
        // Definitions the admin switched off must never be asked for.
        ApiAndParams.activeOnly: "1",
      },
      isPost: false,
    );

    // A non-200 comes back as null. The endpoint is newer than the rest of the
    // API, so servers that have not been updated 404 here. That is cached as
    // "no fields configured" rather than thrown: custom fields are optional
    // decoration on screens that already work without them, and retrying the
    // 404 on every product opened would cost a request each time.
    final Map<String, dynamic> data = response == null
        ? const <String, dynamic>{}
        : json.decode(response);

    final List<CustomField> fields =
        data[ApiAndParams.status].toString() == "1"
        ? CustomFieldList.fromJson(data).fields
              .where((CustomField field) => field.isRenderable)
              .toList(growable: false)
        : const <CustomField>[];

    _cache[cacheKey] = fields;
    return fields;
  }
}
