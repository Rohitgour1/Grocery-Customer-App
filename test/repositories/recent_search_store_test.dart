import 'package:flutter_test/flutter_test.dart';
import 'package:project/helper/sessionManager.dart';
import 'package:project/helper/utils/constant.dart';
import 'package:project/repositories/recentSearchStore.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local search history. There is no server side to this — the API has no
/// history endpoint — so these are the whole specification.
void main() {
  const RecentSearchStore store = RecentSearchStore();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    Constant.session = SessionManager(
      prefs: await SharedPreferences.getInstance(),
    );
  });

  test('starts empty', () {
    expect(store.load(), isEmpty);
  });

  test('newest query comes first', () {
    store.add('milk');
    store.add('bread');
    expect(store.load(), <String>['bread', 'milk']);
  });

  test('blank queries are not recorded', () {
    store.add('   ');
    store.add('');
    expect(store.load(), isEmpty);
  });

  test('queries are stored trimmed', () {
    store.add('  milk  ');
    expect(store.load(), <String>['milk']);
  });

  test('re-searching an old query moves it up instead of duplicating it', () {
    store.add('milk');
    store.add('bread');
    store.add('milk');
    expect(store.load(), <String>['milk', 'bread']);
  });

  test('de-duplication ignores case, and the newest casing wins', () {
    store.add('Milk');
    store.add('MILK');
    expect(store.load(), <String>['MILK']);
  });

  test('history is capped, oldest falling off the end', () {
    for (int i = 0; i < RecentSearchStore.maxEntries + 5; i++) {
      store.add('query $i');
    }
    final List<String> stored = store.load();
    expect(stored, hasLength(RecentSearchStore.maxEntries));
    expect(stored.first, 'query ${RecentSearchStore.maxEntries + 4}');
    expect(stored, isNot(contains('query 0')));
  });

  test('remove drops one entry and leaves the rest in order', () {
    store.add('milk');
    store.add('bread');
    store.add('eggs');
    store.remove('bread');
    expect(store.load(), <String>['eggs', 'milk']);
  });

  test('remove matches case-insensitively', () {
    store.add('Milk');
    store.remove('milk');
    expect(store.load(), isEmpty);
  });

  test('clear empties the history', () {
    store.add('milk');
    store.clear();
    expect(store.load(), isEmpty);
  });

  test('history is scoped per module', () {
    Constant.session.setModuleId("1", isRefresh: false);
    store.add('bread');

    Constant.session.setModuleId("2", isRefresh: false);
    // Pharmacy must not offer a grocery query, and vice versa.
    expect(store.load(), isEmpty);
    store.add('paracetamol');
    expect(store.load(), <String>['paracetamol']);

    Constant.session.setModuleId("1", isRefresh: false);
    expect(store.load(), <String>['bread']);
  });

  test('a corrupt stored blob reads as no history rather than throwing', () {
    Constant.session.setData(
      "${SessionManager.keyRecentProductSearches}_${Constant.session.getModuleId()}",
      'not json at all',
      false,
    );
    expect(store.load(), isEmpty);
    // And the next write repairs it.
    store.add('milk');
    expect(store.load(), <String>['milk']);
  });
}
