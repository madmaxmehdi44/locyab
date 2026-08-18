import 'package:flutter_test/flutter_test.dart';
import 'package:locyab/domain/transmission_interval.dart';

void main() {
  group('TransmissionInterval', () {
    test('default interval is 60 seconds', () {
      expect(
        TransmissionInterval.defaultInterval.seconds,
        equals(60),
      );
    });

    test('creates from minutes', () {
      final interval = TransmissionInterval.fromMinutes(2);
      expect(interval.seconds, equals(120));
      expect(interval.minutes, equals(2));
    });

    test('converts seconds to minutes', () {
      const interval = TransmissionInterval(seconds: 90);
      expect(interval.minutes, equals(1));
    });

    test('create succeeds within range', () {
      final interval = TransmissionInterval.tryCreate(30);
      expect(interval, isNotNull);
      expect(interval!.seconds, equals(30));
    });

    test('create succeeds at minimum', () {
      final interval = TransmissionInterval.tryCreate(5);
      expect(interval, isNotNull);
      expect(interval!.seconds, equals(5));
    });

    test('create succeeds at maximum', () {
      final interval = TransmissionInterval.tryCreate(86400);
      expect(interval, isNotNull);
      expect(interval!.seconds, equals(86400));
    });

    test('create returns null below minimum', () {
      final interval = TransmissionInterval.tryCreate(4);
      expect(interval, isNull);
    });

    test('create returns null above maximum', () {
      final interval = TransmissionInterval.tryCreate(86401);
      expect(interval, isNull);
    });

    test('create returns null for zero', () {
      final interval = TransmissionInterval.tryCreate(0);
      expect(interval, isNull);
    });

    test('create returns null for negative', () {
      final interval = TransmissionInterval.tryCreate(-10);
      expect(interval, isNull);
    });

    test('equality', () {
      const a = TransmissionInterval(seconds: 60);
      const b = TransmissionInterval(seconds: 60);
      const c = TransmissionInterval(seconds: 120);
      expect(a, equals(b));
      expect(a, isNot(equals(c)));
    });

    test('toString', () {
      const interval = TransmissionInterval(seconds: 120);
      expect(interval.toString(), contains('120'));
      expect(interval.toString(), contains('2 min'));
    });
  });
}
