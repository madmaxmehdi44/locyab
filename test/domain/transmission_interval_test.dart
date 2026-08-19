import 'package:flutter_test/flutter_test.dart';
import 'package:locyab/domain/transmission_interval.dart';

void main() {
  group('TransmissionInterval', () {
    group('valid creation', () {
      test('creates with default valid value', () {
        final interval = TransmissionInterval(seconds: 300);
        expect(interval.seconds, equals(300));
      });

      test('creates at minimum boundary', () {
        final interval = TransmissionInterval(
          seconds: TransmissionInterval.minSeconds,
        );
        expect(interval.seconds, equals(TransmissionInterval.minSeconds));
      });

      test('creates at maximum boundary', () {
        final interval = TransmissionInterval(
          seconds: TransmissionInterval.maxSeconds,
        );
        expect(interval.seconds, equals(TransmissionInterval.maxSeconds));
      });

      test('fromMinutes creates correctly', () {
        final interval = TransmissionInterval.fromMinutes(5);
        expect(interval.seconds, equals(300));
      });

      test('fromMinutes for 1 minute', () {
        final interval = TransmissionInterval.fromMinutes(1);
        expect(interval.seconds, equals(60));
        expect(interval.minutes, equals(1));
      });

      test('fromMinutes for 24 hours', () {
        final interval = TransmissionInterval.fromMinutes(1440);
        expect(interval.seconds, equals(86400));
      });
    });

    group('invalid creation', () {
      test('throws for seconds below minimum', () {
        expect(
          () => TransmissionInterval(seconds: 59),
          throwsA(isA<AssertionError>()),
        );
      });

      test('throws for seconds above maximum', () {
        expect(
          () => TransmissionInterval(seconds: 86401),
          throwsA(isA<AssertionError>()),
        );
      });

      test('tryCreate returns null for seconds below minimum', () {
        final result = TransmissionInterval.tryCreate(59);
        expect(result, isNull);
      });

      test('tryCreate returns null for seconds above maximum', () {
        final result = TransmissionInterval.tryCreate(86401);
        expect(result, isNull);
      });

      test('tryCreate returns valid for boundary values', () {
        expect(
          TransmissionInterval.tryCreate(TransmissionInterval.minSeconds),
          isNotNull,
        );
        expect(
          TransmissionInterval.tryCreate(TransmissionInterval.maxSeconds),
          isNotNull,
        );
      });

      test('fromMinutes throws for zero minutes', () {
        expect(
          () => TransmissionInterval.fromMinutes(0),
          throwsA(isA<ArgumentError>()),
        );
      });

      test('fromMinutes throws for negative minutes', () {
        expect(
          () => TransmissionInterval.fromMinutes(-5),
          throwsA(isA<ArgumentError>()),
        );
      });

      test('fromMinutes throws for minutes that exceed max', () {
        expect(
          () => TransmissionInterval.fromMinutes(1441),
          throwsA(isA<ArgumentError>()),
        );
      });
    });

    group('minutes conversion', () {
      test('returns correct minutes', () {
        final interval = TransmissionInterval(seconds: 300);
        expect(interval.minutes, equals(5));
      });

      test('rounds down', () {
        final interval = TransmissionInterval(seconds: 90);
        expect(interval.minutes, equals(1));
      });

      test('120 seconds = 2 minutes', () {
        final interval = TransmissionInterval(seconds: 120);
        expect(interval.minutes, equals(2));
      });
    });

    group('description', () {
      test('returns minutes for sub-hour intervals', () {
        final interval = TransmissionInterval(seconds: 300);
        expect(interval.description, equals('5 min'));
      });

      test('returns hours for hour-aligned intervals', () {
        final interval = TransmissionInterval(seconds: 3600);
        expect(interval.description, equals('1 h'));
      });

      test('returns hours and minutes for mixed intervals', () {
        final interval = TransmissionInterval(seconds: 3900); // 1h 5m
        expect(interval.description, equals('1 h 5 min'));
      });

      test('returns 24h for max interval', () {
        final interval = TransmissionInterval(seconds: 86400);
        expect(interval.description, equals('24 h'));
      });
    });

    group('equality', () {
      test('equal intervals are equal', () {
        const a = TransmissionInterval(seconds: 300);
        const b = TransmissionInterval(seconds: 300);
        expect(a, equals(b));
      });

      test('different intervals are not equal', () {
        const a = TransmissionInterval(seconds: 300);
        const b = TransmissionInterval(seconds: 600);
        expect(a, isNot(equals(b)));
      });

      test('hashCode is consistent', () {
        const a = TransmissionInterval(seconds: 300);
        const b = TransmissionInterval(seconds: 300);
        expect(a.hashCode, equals(b.hashCode));
      });
    });

    test('defaultSeconds constant is valid', () {
      final interval = TransmissionInterval.tryCreate(
        TransmissionInterval.defaultSeconds,
      );
      expect(interval, isNotNull);
      expect(interval!.seconds, equals(TransmissionInterval.defaultSeconds));
    });

    test('toString includes seconds', () {
      final interval = TransmissionInterval(seconds: 300);
      expect(interval.toString(), contains('300'));
    });
  });
}
