import 'package:flutter_test/flutter_test.dart';
import 'package:project/models/timeSlots.dart';

Map<String, dynamic> _express({
  int? durationMinutes = 10,
  dynamic lastOrderTime,
  int moduleId = 1,
}) => {
      'id': 25,
      'module_id': moduleId,
      'slot_type': 'express',
      'from_time': null,
      'to_time': null,
      'last_order_time': lastOrderTime,
      'duration_minutes': durationMinutes,
      'status': 1,
      'is_free_delivery': 0,
      'default_title': 't2',
      'translations': {'lang': 'en', 'title': 't2'},
    };

Map<String, dynamic> _fixed() => {
      'id': 19,
      'module_id': 1,
      'slot_type': 'fixed',
      'from_time': '06:00:00',
      'to_time': '11:00:00',
      'last_order_time': '10:59:00',
      'duration_minutes': null,
      'status': 1,
      'is_free_delivery': 0,
      'default_title': 'Morning 6 To 11',
      'translations': {'lang': 'en', 'title': 'Morning 6 To 11'},
    };

void main() {
  group('TimeSlots express fields', () {
    test('parses the live express payload', () {
      final TimeSlots s = TimeSlots.fromJson(_express());

      expect(s.slotType, 'express');
      expect(s.isExpress, isTrue);
      expect(s.durationMinutes, 10);
      expect(s.moduleId, '1');
    });

    test('a fixed slot keeps a null duration and is not express', () {
      final TimeSlots s = TimeSlots.fromJson(_fixed());

      expect(s.isExpress, isFalse);
      expect(s.durationMinutes, isNull);
      expect(s.fromTime, '06:00:00');
    });

    test('slot_type absent defaults to fixed, not express', () {
      final Map<String, dynamic> json = _fixed()..remove('slot_type');

      expect(TimeSlots.fromJson(json).isExpress, isFalse);
    });

    test('a null last_order_time survives as the string "null"', () {
      // The checkout filter splits on ":" and keeps the slot when the parse
      // fails, which is what makes a cut-off-less express slot always open.
      final TimeSlots s = TimeSlots.fromJson(_express(lastOrderTime: null));

      expect(s.lastOrderTime.split(':').length, lessThan(3));
    });

    test('an express slot with a cut-off keeps it', () {
      final TimeSlots s = TimeSlots.fromJson(
        _express(lastOrderTime: '06:45:00'),
      );

      expect(s.lastOrderTime, '06:45:00');
      expect(s.lastOrderTime.split(':').length, 3);
    });

    test('round-trips the new fields through toJson', () {
      final Map<String, dynamic> json = TimeSlots.fromJson(_express()).toJson();

      expect(json['slot_type'], 'express');
      expect(json['duration_minutes'], 10);
      expect(json['module_id'], '1');
    });

    test('a non-numeric duration reads as null rather than throwing', () {
      final TimeSlots s = TimeSlots.fromJson(
        _express()..['duration_minutes'] = 'soon',
      );

      expect(s.durationMinutes, isNull);
    });
  });

  group('TimeSlotsData across the Fixed / Quick split', () {
    // Live payloads, 2026-09-09. Fixed carries the day fields, Quick carries a
    // duration and neither day field.
    Map<String, dynamic> data(Map<String, dynamic> extra) => {
      'time_slots_is_enabled': '1',
      'time_slots': <Map<String, dynamic>>[],
      ...extra,
    };

    test('a Fixed module keeps its day fields', () {
      final TimeSlotsData d = TimeSlotsData.fromJson(
        data({
          'time_slots_allowed_days': '1',
          'delivery_estimate_days': '1',
          'time_slots': [_fixed()],
        }),
      );

      expect(d.timeSlotsAllowedDays, '1');
      expect(d.estimateDeliveryDays, '1');
      expect(d.timeSlots.single.isExpress, isFalse);
    });

    test('a Quick module parses with neither day field present', () {
      final TimeSlotsData d = TimeSlotsData.fromJson(
        data({
          'time_slots_is_enabled': 'true',
          'time_slots': [_express()],
        }),
      );

      expect(d.timeSlots.single.isExpress, isTrue);
      expect(d.timeSlots.single.durationMinutes, 10);
      // Absent, not zero — the day strip keys off this being unparseable.
      expect(int.tryParse(d.timeSlotsAllowedDays), isNull);
    });

    test('a disabled module carries no slots', () {
      final TimeSlotsData d = TimeSlotsData.fromJson(
        data({'time_slots_is_enabled': 0}),
      );

      expect(d.timeSlots, isEmpty);
    });
  });
}
