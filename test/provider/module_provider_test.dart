import 'package:flutter_test/flutter_test.dart';
import 'package:project/helper/sessionManager.dart';
import 'package:project/helper/utils/constant.dart';
import 'package:project/models/module.dart';
import 'package:project/provider/moduleProvider.dart';
import 'package:shared_preferences/shared_preferences.dart';

ModuleModel _module(int id) => ModuleModel(
  id: id,
  name: "Module $id",
  description: "",
  imageUrl: "",
  status: 1,
  sort: id,
  slug: "module-$id",
);

/// switchModule is fed straight from notification payloads, so it has to
/// shrug off ids the app can't use.
void main() {
  late ModuleProvider provider;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    Constant.session = SessionManager(
      prefs: await SharedPreferences.getInstance(),
    );
    Constant.session.setModuleId("1", isRefresh: false);
    provider = ModuleProvider();
  });

  group('ModuleProvider.switchModule', () {
    test('switches to a listed module', () {
      provider.modules = [_module(1), _module(4)];

      expect(provider.switchModule("4"), isTrue);
      expect(provider.activeModuleId, "4");
    });

    test('reports no change for the active module', () {
      provider.modules = [_module(1), _module(4)];

      expect(provider.switchModule("1"), isFalse);
    });

    test('ignores blank and non-numeric payload ids', () {
      provider.modules = [_module(1), _module(4)];

      for (final String id in ["", " ", "null"]) {
        expect(provider.switchModule(id), isFalse, reason: "id '$id'");
      }
      expect(provider.activeModuleId, "1");
    });

    test('ignores a module missing from the loaded list', () {
      provider.modules = [_module(1), _module(2)];

      expect(provider.switchModule("4"), isFalse);
      expect(provider.activeModuleId, "1");
    });

    test('trusts the id before modules have loaded', () {
      expect(provider.switchModule("4"), isTrue);
      expect(provider.activeModuleId, "4");
    });
  });
}
