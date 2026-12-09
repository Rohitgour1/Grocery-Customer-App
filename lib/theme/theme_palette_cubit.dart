import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart' show Cubit;
import 'package:project/helper/utils/generalImports.dart';

/// The admin-driven Kigen palettes from `GET /api/theme` — one
/// [KigenPrimitives] ramp per module, keyed by module id.
///
/// Brand colour is per module: the admin seeds a primary and a neutral on each
/// module's Theme Settings page, so switching from Grocery to Pharmacy reskins
/// the app the way switching stores would. Status colours are global — the
/// panel manages one set and the API carries them in a single module block —
/// so every ramp here shares them.
///
/// Light and dark differ only in which stop each semantic role reads and the
/// semantic layer already owns that choice, so this is N ramps, not N x 2.
/// Immutable; the cubit swaps the whole state on a change.
class ThemePaletteState {
  /// module id -> that module's ramp. Empty until a payload parses.
  final Map<String, KigenPrimitives> byModule;

  /// The module being painted right now — mirrors `session.getModuleId()`.
  final String activeModuleId;

  /// The module the admin flagged `module_is_default`, used when [byModule]
  /// has nothing for [activeModuleId].
  final String defaultModuleId;

  const ThemePaletteState({
    required this.byModule,
    required this.activeModuleId,
    required this.defaultModuleId,
  });

  /// Offline default — brand #FF9900 until the API/cache supplies one.
  static const ThemePaletteState fallback = ThemePaletteState(
    byModule: <String, KigenPrimitives>{},
    activeModuleId: "",
    defaultModuleId: "",
  );

  /// The ramp to paint. Degrades a step at a time: the active module, then the
  /// admin's default, then the Figma default. Every step is reachable in
  /// practice — a module added server-side before the app has refetched lands
  /// on the second, a cold first launch with no network on the third.
  KigenPrimitives get primitives =>
      byModule[activeModuleId] ??
      byModule[defaultModuleId] ??
      KigenPrimitives.fallback;

  ThemePaletteState copyWith({
    Map<String, KigenPrimitives>? byModule,
    String? activeModuleId,
    String? defaultModuleId,
  }) => ThemePaletteState(
    byModule: byModule ?? this.byModule,
    activeModuleId: activeModuleId ?? this.activeModuleId,
    defaultModuleId: defaultModuleId ?? this.defaultModuleId,
  );

  /// Value equality so an unchanged refresh cannot emit, and an emit that
  /// changes nothing cannot flash the 300ms theme crossfade.
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! ThemePaletteState) return false;
    if (other.activeModuleId != activeModuleId ||
        other.defaultModuleId != defaultModuleId ||
        other.byModule.length != byModule.length) {
      return false;
    }
    for (final MapEntry<String, KigenPrimitives> e in byModule.entries) {
      if (other.byModule[e.key] != e.value) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    activeModuleId,
    defaultModuleId,
    Object.hashAllUnordered(
      byModule.entries.map((e) => Object.hash(e.key, e.value)),
    ),
  );
}

/// Owns the theme palette lifecycle: warm-start from cache, then a background
/// `/api/theme` refresh that only emits when a module's server `timestamp`
/// differs.
///
/// `main.dart` reads [primitives] off the emitted state and feeds it to
/// `buildKigenTheme`, so the semantic + component layers reflow with no
/// call-site changes. Companion to the plan in `dynamic_theme_system_guide.md`.
class ThemePaletteCubit extends Cubit<ThemePaletteState> {
  /// module id -> that module's server `timestamp`. Each module is stamped
  /// separately, so an edit to one is not hidden by another being unchanged.
  Map<String, String> _timestamps = <String, String>{};

  ThemePaletteCubit() : super(ThemePaletteState.fallback) {
    _loadCache();
  }

  /// Convenience passthrough to the current state.
  KigenPrimitives get primitives => state.primitives;

  /// Warm-start from the last cached payload. Silent on any parse miss — a bad
  /// cache just keeps the fallback until [refresh] repopulates it.
  void _loadCache() {
    final String raw = Constant.session.getData(SessionManager.keyThemePalette);
    if (raw.isEmpty) {
      debugPrint("THEME no cache — starting on #FF9900 fallback");
      // Still record which module is active, so the first parsed payload has
      // something to key on rather than emitting an empty active id.
      emit(state.copyWith(activeModuleId: Constant.session.getModuleId()));
      return;
    }
    try {
      emit(_parse(json.decode(raw) as Map<String, dynamic>));
      debugPrint(
        "THEME warm-started from cache: ${state.byModule.length} module(s), "
        "active ${state.activeModuleId}",
      );
    } catch (e) {
      debugPrint("THEME cache parse failed: $e");
    }
  }

  /// Repaint for a different module. Called on a module switch and whenever the
  /// stored module id is corrected; a no-op when nothing moved.
  void setActiveModule(String moduleId) {
    if (moduleId.trim().isEmpty || moduleId == state.activeModuleId) return;
    debugPrint("THEME active module ${state.activeModuleId} -> $moduleId");
    emit(state.copyWith(activeModuleId: moduleId));
  }

  /// Fetch `/api/theme`, and if any module's palette changed, cache it and
  /// emit. No-ops when the request fails, the envelope isn't `status:1`, or
  /// every timestamp matches the cached one.
  ///
  /// A bare [Dio] on purpose rather than the shared `sendApiRequest`: that one
  /// triggers a logout on 401, which must never be a side effect of a background
  /// theme poll. `/api/theme` is public; only the app access key is sent.
  Future<void> refresh() async {
    try {
      // Full URL: /api/theme sits outside the customer/ baseUrl.
      final Response<dynamic> res = await Dio().get<dynamic>(
        "${Constant.hostUrl}api/theme",
        options: Options(
          headers: const {
            "accept": "application/json",
            "x-access-key": "903361",
          },
          responseType: ResponseType.json,
          // A theme poll is never worth holding a launch open for.
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );
      debugPrint("THEME /api/theme -> HTTP ${res.statusCode}");
      if (res.statusCode != 200 || res.data == null) return;

      // Dio decodes json itself, but only when the server sets the content type;
      // fall back to decoding the raw body when it does not.
      final Map<String, dynamic> map = Map<String, dynamic>.from(
        res.data is String
            ? json.decode(res.data as String) as Map
            : res.data as Map,
      );
      if (map['status'].toString() != '1' || map['data'] == null) {
        debugPrint("THEME rejected envelope: ${map['status']}");
        return;
      }

      final Map<String, dynamic> data = Map<String, dynamic>.from(map['data']);
      if (_timestamps.isNotEmpty && _sameTimestamps(data)) {
        debugPrint("THEME unchanged — cache stands");
        return; // unchanged — nothing to rebuild
      }

      // Parse before caching so a payload the app cannot read never becomes the
      // warm-start cache.
      final ThemePaletteState parsed = _parse(data);
      Constant.session.setData(
        SessionManager.keyThemePalette,
        json.encode(data),
        false,
      );
      debugPrint(
        "THEME applied: ${parsed.byModule.length} module(s), "
        "active ${parsed.activeModuleId}, default ${parsed.defaultModuleId}, "
        "primary500 ${parsed.primitives.primary500}",
      );
      emit(parsed);
    } catch (e) {
      // Network/parse failure: keep whatever is already applied (cache/fallback).
      debugPrint("THEME refresh failed: $e");
    }
  }

  /// True when every module block carries the timestamp already parsed. A new
  /// module appearing counts as a change, which is why the lengths are compared
  /// as well as the values.
  bool _sameTimestamps(Map<String, dynamic> data) {
    final Map<String, String> incoming = _timestampsIn(data);
    if (incoming.length != _timestamps.length) return false;
    for (final MapEntry<String, String> e in incoming.entries) {
      if (_timestamps[e.key] != e.value) return false;
    }
    return true;
  }

  Map<String, String> _timestampsIn(Map<String, dynamic> data) {
    final Map<String, String> out = <String, String>{};
    for (final MapEntry<String, dynamic> e in data.entries) {
      final dynamic block = e.value;
      if (block is Map) out[e.key] = block['timestamp']?.toString() ?? "";
    }
    return out;
  }

  /// Parse a `/api/theme` `data` object into one ramp per module.
  ///
  /// The payload is keyed by module id, each block carrying that module's own
  /// `primary`/`neutral` plus the module metadata. `seed_primary`/`seed_neutral`
  /// are the admin's inputs and are ignored — the server already expanded them
  /// into the 11 stops the token layers read.
  ThemePaletteState _parse(Map<String, dynamic> data) {
    Map<String, dynamic>? m(dynamic v) =>
        v is Map ? Map<String, dynamic>.from(v) : null;

    // Only the module blocks; anything else at this level (counters, flags a
    // later backend adds) is skipped rather than treated as a palette.
    final Map<String, Map<String, dynamic>> blocks =
        <String, Map<String, dynamic>>{};
    for (final MapEntry<String, dynamic> e in data.entries) {
      final Map<String, dynamic>? block = m(e.value);
      if (block != null && block['primary'] is Map && block['neutral'] is Map) {
        blocks[e.key] = block;
      }
    }

    // Status ramps are global. The API writes them into one block rather than
    // repeating them, so they are collected once and shared by every module —
    // preferring the default module's copy, then any block that has a full set.
    // Nothing found leaves them null and [KigenPrimitives.fromApiMaps] uses the
    // Figma defaults.
    final Map<String, dynamic>? statusBlock = _globalStatusBlock(blocks);

    final Map<String, KigenPrimitives> byModule = <String, KigenPrimitives>{};
    String defaultModuleId = "";

    for (final MapEntry<String, Map<String, dynamic>> e in blocks.entries) {
      final Map<String, dynamic> block = e.value;
      if (block['module_is_default'] == true) defaultModuleId = e.key;
      try {
        final KigenPrimitives ramp = KigenPrimitives.fromApiMaps(
          primary: m(block['primary'])!,
          neutral: m(block['neutral'])!,
          success: m(statusBlock?['success']),
          error: m(statusBlock?['error']),
          warn: m(statusBlock?['warn']),
          info: m(statusBlock?['info']),
        );
        byModule[e.key] = _withUsableNeutral(ramp, e.key);
      } catch (err) {
        // One malformed module must not cost the other three their colours.
        debugPrint("THEME module ${e.key} skipped: $err");
      }
    }

    // The default module drives the X-Module-Id header too, not just the
    // palette — persisted here because it is the only place the app learns it,
    // and `getModuleId()` reads it whenever the user has not chosen a module.
    Constant.session.setDefaultModuleId(defaultModuleId);

    // Stamped last: a payload that throws halfway would otherwise leave the
    // timestamps set, and every later refresh would skip it as "unchanged".
    _timestamps = _timestampsIn(data);

    return ThemePaletteState(
      byModule: byModule,
      activeModuleId: Constant.session.getModuleId(),
      defaultModuleId: defaultModuleId,
    );
  }

  /// The block holding the global status ramps: the default module's if it has
  /// them, otherwise the first block that does.
  Map<String, dynamic>? _globalStatusBlock(
    Map<String, Map<String, dynamic>> blocks,
  ) {
    bool complete(Map<String, dynamic> b) =>
        b['success'] is Map &&
        b['error'] is Map &&
        b['warn'] is Map &&
        b['info'] is Map;

    Map<String, dynamic>? firstComplete;
    for (final Map<String, dynamic> block in blocks.values) {
      if (!complete(block)) continue;
      if (block['module_is_default'] == true) return block;
      firstComplete ??= block;
    }
    if (firstComplete == null) {
      debugPrint("THEME no status ramps in payload — using Figma defaults");
    }
    return firstComplete;
  }

  /// Guards against a neutral seed that expands to a flat ramp.
  ///
  /// An admin who seeds `#FFFFFF` gets stops 50-500 back as the same white, so
  /// borders, dividers, chip fills and muted surfaces paint white on white and
  /// the UI loses its structure. Substituting the Figma neutral keeps the
  /// module's own brand primary while leaving the chrome visible.
  ///
  /// Deliberately narrow — it catches the ramp that is genuinely unusable, not
  /// merely a low-contrast one, so a buyer choosing a subtle neutral on purpose
  /// is unaffected. Panel-side validation is the real fix; this is the backstop
  /// for an app running against a backend that does not have it yet.
  KigenPrimitives _withUsableNeutral(KigenPrimitives p, String moduleId) {
    final bool degenerate =
        p.neutral50 == p.neutral300 && p.neutral300 == p.neutral500;
    if (!degenerate) return p;
    debugPrint(
      "THEME module $moduleId has a flat neutral (${p.neutral500}) — "
      "substituting the default neutral so borders stay visible",
    );
    return p.withNeutralOf(KigenPrimitives.fallback);
  }
}
