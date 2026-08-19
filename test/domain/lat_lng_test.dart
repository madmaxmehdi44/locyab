import 'package:flutter_test/flutter_test.dart';
import 'package:locyab/domain/lat_lng.dart';

void main() {
  group('LatLng', () {
    test('creates valid coordinate', () {
      const location = LatLng(latitude: 35.721903, longitude: 51.334812);
      expect(location.latitude, equals(35.721903));
      expect(location.longitude, equals(51.334812));
    });

    test('validates latitude within [-90, 90]', () {
      // Valid boundary
      const loc = LatLng(latitude: 90.0, longitude: 0);
      expect(loc.latitude, equals(90.0));

      const loc2 = LatLng(latitude: -90.0, longitude: 0);
      expect(loc2.latitude, equals(-90.0));
    });

    test('validates longitude within [-180, 180]', () {
      const loc = LatLng(latitude: 0, longitude: 180.0);
      expect(loc.longitude, equals(180.0));

      const loc2 = LatLng(latitude: 0, longitude: -180.0);
      expect(loc2.longitude, equals(-180.0));
    });

    test('throws for latitude > 90', () {
      expect(
        () => LatLng(latitude: 90.01, longitude: 0),
        throwsA(isA<AssertionError>()),
      );
    });

    test('throws for latitude < -90', () {
      expect(
        () => LatLng(latitude: -90.01, longitude: 0),
        throwsA(isA<AssertionError>()),
      );
    });

    test('throws for longitude > 180', () {
      expect(
        () => LatLng(latitude: 0, longitude: 180.01),
        throwsA(isA<AssertionError>()),
      );
    });

    test('throws for longitude < -180', () {
      expect(
        () => LatLng(latitude: 0, longitude: -180.01),
        throwsA(isA<AssertionError>()),
      );
    });

    test('copyWith creates correct copy', () {
      const original = LatLng(latitude: 10.0, longitude: 20.0);
      final copy = original.copyWith(latitude: 15.0);
      expect(copy.latitude, equals(15.0));
      expect(copy.longitude, equals(20.0));
    });

    test('copyWith with no changes returns equal value', () {
      const original = LatLng(latitude: 10.0, longitude: 20.0);
      final copy = original.copyWith();
      expect(copy, equals(original));
    });

    test('equality works for same coordinates', () {
      const a = LatLng(latitude: 45.0, longitude: -120.0);
      const b = LatLng(latitude: 45.0, longitude: -120.0);
      expect(a, equals(b));
    });

    test('inequality works for different coordinates', () {
      const a = LatLng(latitude: 45.0, longitude: -120.0);
      const b = LatLng(latitude: 45.1, longitude: -120.0);
      expect(a, isNot(equals(b)));
    });

    test('hashCode is consistent', () {
      const a = LatLng(latitude: 45.0, longitude: -120.0);
      const b = LatLng(latitude: 45.0, longitude: -120.0);
      expect(a.hashCode, equals(b.hashCode));
    });

    test('toString returns readable format', () {
      const loc = LatLng(latitude: 35.721903, longitude: 51.334812);
      expect(loc.toString(), contains('35.721903'));
      expect(loc.toString(), contains('51.334812'));
    });
  });

  group('CoordinateParseResult', () {
    test('success result has null error', () {
      final result = CoordinateParseResult.ok(
        const LatLng(latitude: 10.0, longitude: 20.0),
      );
      expect(result.isSuccess, isTrue);
      expect(result.isFailure, isFalse);
      expect(result.value, isNotNull);
      expect(result.error, isNull);
    });

    test('failure result has null value', () {
      final result = CoordinateParseResult.failure('bad input');
      expect(result.isFailure, isTrue);
      expect(result.isSuccess, isFalse);
      expect(result.value, isNull);
      expect(result.error, equals('bad input'));
    });

    test('success const has null value and error', () {
      const result = CoordinateParseResult.success;
      expect(result.isSuccess, isTrue);
      expect(result.value, isNull);
      expect(result.error, isNull);
    });
  });
}
