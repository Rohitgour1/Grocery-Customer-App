import 'package:project/helper/utils/generalImports.dart';

/// The queries this device has searched, newest first.
///
/// Local only — the API has no search history endpoint — and scoped per
/// multi-module, because the modules do not share a catalogue: a pharmacy
/// search has no business being suggested inside grocery.
///
/// Reads come off `SharedPreferences`, which `SessionManager` has already
/// loaded by the time any screen builds, so [load] is synchronous and the
/// recents row paints on the first frame rather than after a future settles.
class RecentSearchStore {
  const RecentSearchStore();

  /// Cap on stored queries. Ten fills the sheet on a small phone without
  /// scrolling; older entries fall off the end.
  static const int maxEntries = 10;

  static String _key() =>
      "${SessionManager.keyRecentProductSearches}_${Constant.session.getModuleId()}";

  /// Stored queries, newest first. Empty when nothing was ever searched, or
  /// when the stored blob no longer parses — a corrupt history is not worth
  /// surfacing to the user, and the next [add] overwrites it.
  List<String> load() {
    final String raw = Constant.session.getData(_key());
    if (raw.isEmpty) return const <String>[];
    try {
      final Object? decoded = json.decode(raw);
      if (decoded is! List) return const <String>[];
      return decoded
          .map((Object? e) => e?.toString() ?? "")
          .where((String e) => e.isNotEmpty)
          .take(maxEntries)
          .toList(growable: false);
    } catch (_) {
      return const <String>[];
    }
  }

  /// Records [query] as the most recent search.
  ///
  /// Case-insensitively de-duplicated, and re-searching an old query moves it
  /// back to the top rather than adding a second row. The stored casing is
  /// whatever the user typed most recently.
  void add(String query) {
    final String trimmed = query.trim();
    if (trimmed.isEmpty) return;

    final String lower = trimmed.toLowerCase();
    final List<String> next = <String>[
      trimmed,
      ...load().where((String e) => e.toLowerCase() != lower),
    ].take(maxEntries).toList(growable: false);

    Constant.session.setData(_key(), json.encode(next), false);
  }

  /// Drops one query — the per-row delete.
  void remove(String query) {
    final String lower = query.trim().toLowerCase();
    final List<String> next = load()
        .where((String e) => e.toLowerCase() != lower)
        .toList(growable: false);
    Constant.session.setData(_key(), json.encode(next), false);
  }

  /// Drops the whole history for the active module — the "Clear" action.
  void clear() => Constant.session.setData(_key(), "", false);
}
