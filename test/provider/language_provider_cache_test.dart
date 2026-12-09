import 'package:flutter_test/flutter_test.dart';
import 'package:project/helper/utils/generalImports.dart';
import 'package:project/models/languageList.dart';
import 'package:project/provider/appLanguageProvider.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    Constant.session = SessionManager(prefs: prefs);
  });

  test('LanguageProvider maintains language list in memory without resetting', () {
    final provider = LanguageProvider();
    expect(provider.languages, isEmpty);

    provider.languages = [
      LanguageListData(id: '1', name: 'English', code: 'en', isDefault: '1'),
      LanguageListData(id: '2', name: 'Spanish', code: 'es', isDefault: '0'),
    ];

    expect(provider.languages.length, 2);
    expect(provider.languages.first.name, 'English');

    provider.clearLanguageCache();
    expect(provider.languages.length, 2);
  });
}
