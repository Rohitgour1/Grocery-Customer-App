import 'package:flutter_test/flutter_test.dart';
import 'package:project/helper/utils/generalMethods.dart';

/// Guards the size-filter split. The keys come from `sizeWidget` as
/// `"<size>-<unitId>"`, and both halves have to come off the same entry —
/// the earlier index-parity version only produced the right answer because
/// the filter sheet was aliasing its list into `Constant` and appending
/// every key twice.
void main() {
  group('getSizeListSizesAndIds', () {
    test('splits each key into its size and unit id', () {
      final List<List<String>> parts = getSizeListSizesAndIds([
        "500-1",
        "1000-2",
        "250-3",
      ]);

      expect(parts[0], ["500", "1000", "250"]);
      expect(parts[1], ["1", "2", "3"]);
    });

    test('a single selection keeps its own unit id', () {
      final List<List<String>> parts = getSizeListSizesAndIds(["1000-2"]);

      expect(parts[0], ["1000"]);
      expect(parts[1], ["2"]);
    });

    test('empty selection yields two empty lists', () {
      final List<List<String>> parts = getSizeListSizesAndIds([]);

      expect(parts[0], isEmpty);
      expect(parts[1], isEmpty);
    });

    test('a key with no unit id is skipped rather than throwing', () {
      final List<List<String>> parts = getSizeListSizesAndIds([
        "500-1",
        "broken",
      ]);

      expect(parts[0], ["500"]);
      expect(parts[1], ["1"]);
    });
  });

  group('optionalEmailValidation', () {
    test('returns null when email string is empty or whitespace', () {
      expect(optionalEmailValidation(''), isNull);
      expect(optionalEmailValidation('   '), isNull);
    });

    test('returns null when email is a valid format', () {
      expect(optionalEmailValidation('test@example.com'), isNull);
      expect(optionalEmailValidation('user.name@domain.co'), isNull);
    });

    test('returns error string when email is invalid', () {
      expect(optionalEmailValidation('invalid-email'), isNotNull);
      expect(optionalEmailValidation('test@'), isNotNull);
      expect(optionalEmailValidation('@example.com'), isNotNull);
      expect(optionalEmailValidation('test@domain'), isNotNull);
    });
  });
}
