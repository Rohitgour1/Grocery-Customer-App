import 'package:flutter_test/flutter_test.dart';
import 'package:project/models/order.dart';

const String _a =
    'https://egrocer.thewrteam.in/storage/orders/prescriptions/a.jpg';
const String _b =
    'https://egrocer.thewrteam.in/storage/orders/prescriptions/b.jpg';

Map<String, dynamic> _item(String name, String variantId, dynamic urls) => {
  'product_name': name,
  'variant_id': variantId,
  'prescriptions': urls,
};

/// Order summary rebuilds prescription groups from each item's `prescriptions`
/// URLs, the same way the website's order detail page does.
void main() {
  test('items sharing an image set form one group, in item order', () {
    final Order order = Order.fromJson({
      'id': 734,
      'items': [
        _item('vraj', '505', []),
        _item('test', '508', [_a]),
        _item('PCM', '509', [_a]),
        _item('Shelcal', '510', [_b, _a]),
        _item('Mask', '511', [_a, _b]),
      ],
    });

    final List<OrderPrescriptionGroup> groups = order.prescriptionGroups;
    expect(groups, hasLength(2));
    expect(groups[0].productNames, ['test', 'PCM']);
    expect(groups[0].images, [_a]);
    expect(groups[1].productNames, ['Shelcal', 'Mask']);
    expect(groups[1].images, [_b, _a]);
  });

  test('null, non-list and blank prescriptions are ignored', () {
    final Order order = Order.fromJson({
      'id': 1,
      'items': [
        _item('A', '1', null),
        _item('B', '2', 'not a list'),
        _item('C', '3', ['', null, 'null']),
      ],
    });

    expect(order.items!.map((i) => i.prescriptions), everyElement(isEmpty));
    expect(order.prescriptionGroups, isEmpty);
  });

  test('a nameless item is listed by its variant id', () {
    final Order order = Order.fromJson({
      'id': 2,
      'items': [
        {
          'variant_id': '508',
          'prescriptions': [_a],
        },
      ],
    });

    expect(order.prescriptionGroups.single.productNames, ['#508']);
  });

  test('copyWith keeps item prescriptions', () {
    final Order order = Order.fromJson({
      'id': 734,
      'items': [
        _item('test', '508', [_a]),
      ],
    });
    final OrderItem item = order.items!.single.copyWith(itemActiveStatus: '7');

    expect(item.prescriptions, [_a]);
    expect(
      order.copyWith(orderItems: [item]).prescriptionGroups.single.images,
      [_a],
    );
  });
}
