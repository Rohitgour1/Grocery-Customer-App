import 'package:flutter_test/flutter_test.dart';
import 'package:project/helper/utils/generalImports.dart';

import '../../helpers/pump_app.dart';

const Key _trash = Key('trash');
const Key _image = Key('image');

const List<String> _seven = [
  'Tynor Wrist Splint',
  'Flamingo Elbow Support',
  'Karma Wheelchair',
  'Calcimax Tablet',
  'Pigeon Feeding Bottle',
  'Dettol First Aid Spray',
  'Omron HEM 7120 BP Monitor',
];

Future<void> _pumpCard(
  WidgetTester tester,
  List<String> names, {
  required double width,
}) {
  return pumpApp(
    tester,
    Align(
      alignment: AlignmentDirectional.topStart,
      child: SizedBox(
        width: width,
        child: PrescriptionGroupCard(
          number: 1,
          productNames: names,
          trailing: const SizedBox(key: _trash, width: 18, height: 18),
          images: const [SizedBox(key: _image, width: 52, height: 52)],
        ),
      ),
    ),
  );
}

/// The header follows the website's `justify-between flex-wrap`: the covered
/// list shares the pill's line when it fits, and drops below it whole when not.
void main() {
  testWidgets('a short list sits on the pill line', (tester) async {
    await _pumpCard(tester, ['test', 'PCM'], width: 600);

    final Rect pill = tester.getRect(find.text('group 1'));
    final Rect covers = tester.getRect(find.textContaining('covers 2:'));
    expect(covers.center.dy, moreOrLessEquals(pill.center.dy));
    expect(covers.left, greaterThan(pill.right));
  });

  testWidgets('a long list drops below the pill, start-aligned', (
    tester,
  ) async {
    await _pumpCard(tester, _seven, width: 390);

    final Rect pill = tester.getRect(find.text('group 1'));
    final Rect covers = tester.getRect(find.textContaining('covers 7:'));
    expect(covers.top, greaterThan(pill.bottom));
    expect(covers.left, tester.getRect(find.byKey(_image)).left);
  });

  testWidgets('trash stays on the pill line when the list wraps', (
    tester,
  ) async {
    await _pumpCard(tester, _seven, width: 390);

    expect(
      tester.getCenter(find.byKey(_trash)).dy,
      moreOrLessEquals(tester.getCenter(find.text('group 1')).dy),
    );
  });

  testWidgets('a product name is never split across lines', (tester) async {
    await _pumpCard(tester, _seven, width: 390);

    expect(
      find.textContaining(
        '•\u00A0Omron\u00A0HEM\u00A07120\u00A0BP\u00A0Monitor',
      ),
      findsOneWidget,
    );
  });
}
