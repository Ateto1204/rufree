import 'package:flutter_test/flutter_test.dart';
import 'package:urfree/availability/availability_time_utils.dart';

void main() {
  group('computeAllowedMaskForDay', () {
    test('allows overlapping blocks for mid-hour single-day events', () {
      final mask = computeAllowedMaskForDay(
        eventStart: DateTime(2026, 3, 7, 10, 30),
        eventEndExclusive: DateTime(2026, 3, 7, 15, 30),
        dayStartLocal: DateTime(2026, 3, 7),
      );

      expect(mask[9], isFalse);
      expect(mask[10], isTrue);
      expect(mask[11], isTrue);
      expect(mask[15], isTrue);
      expect(mask[16], isFalse);
    });

    test('allows blocks across multi-day event boundaries', () {
      final firstDay = computeAllowedMaskForDay(
        eventStart: DateTime(2026, 3, 7, 22),
        eventEndExclusive: DateTime(2026, 3, 8, 2),
        dayStartLocal: DateTime(2026, 3, 7),
      );
      final secondDay = computeAllowedMaskForDay(
        eventStart: DateTime(2026, 3, 7, 22),
        eventEndExclusive: DateTime(2026, 3, 8, 2),
        dayStartLocal: DateTime(2026, 3, 8),
      );

      expect(firstDay[21], isFalse);
      expect(firstDay[22], isTrue);
      expect(firstDay[23], isTrue);
      expect(secondDay[0], isTrue);
      expect(secondDay[1], isTrue);
      expect(secondDay[2], isFalse);
    });

    test('treats midnight end as exclusive without guessing', () {
      final sameDay = computeAllowedMaskForDay(
        eventStart: DateTime(2026, 3, 7, 20),
        eventEndExclusive: DateTime(2026, 3, 8),
        dayStartLocal: DateTime(2026, 3, 7),
      );
      final nextDay = computeAllowedMaskForDay(
        eventStart: DateTime(2026, 3, 7, 20),
        eventEndExclusive: DateTime(2026, 3, 8),
        dayStartLocal: DateTime(2026, 3, 8),
      );

      expect(sameDay[19], isFalse);
      expect(sameDay[20], isTrue);
      expect(sameDay[23], isTrue);
      expect(nextDay.every((value) => value == false), isTrue);
    });
  });
}
