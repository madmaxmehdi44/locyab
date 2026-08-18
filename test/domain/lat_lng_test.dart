import 'package:flutter_test/flutter_test.dart';
import 'package:locyab/domain/lat_lng.dart';

void main() {
  group('LatLng', () {
    test('creates valid coordinate', () {
      const latLng = LatLng(latitude: 35.721903, longitude: 51.334812);
      expect(latLng.latitude, 35.721903);
      expect(latLng.longitude, 51.334812);
    });

    test('accepts boundary values', () {
      const latLng = LatLng(latitude: 90.0, longitude: 180.0);
      expect(latLng.latitude, 90.0);
      expect(latLng.longitude, 180.0);
    });

    test('accepts negative boundary values', () {
      const latLng = LatLng(latitude: -90.0, longitude: -180.0);
      expect(latLng.latitude, -90.0);
      expect(latLng.longitude, -180.0);
    });

    test('throws on latitude below -90', () {
      expectAssertion(
        () => LatLng(latitude: -90.01, longitude: 0),
      );
    });

    test('throws on latitude above 90', () {
      expectAssertion(
        () => LatLng(latitude: 90.01, longitude: 0),
      );
    });

    test('throws on longitude below -180', () {
      expectAssertion(
        () => LatLng(latitude: 0, longitude: -180.01),
      );
    });

    test('throws on longitude above 180', () {
      expectAssertion(
        () => LatLng(latitude: 0, longitude: 180.01),
      );
    });
  });

  group('LatLng equality', () {
    test('equal coordinates are equal', () {
      const a = LatLng(latitude: 35.0, longitude: 51.0);
      const b = LatLng(latitude: 35.0, longitude: 51.0);
      expect(a, equals(b));
    });

    test('different coordinates are not equal', () {
      const a = LatLng(latitude: 35.0, longitude: 51.0);
      const b = LatLng(latitude: 36.0, longitude: 51.0);
      expect(a, isNot(equals(b)));
    });

    test('hashCode is consistent with equality', () {
      const a = LatLng(latitude: 40.0, longitude: 50.0);
      const b = LatLng(latitude: 40.0, longitude: 50.0);
      expect(a.hashCode, equals(b.hashCode));
    });
  });

  group('LatLng copyWith', () {
    test('changes latitude', () {
      const original = LatLng(latitude: 35.0, longitude: 51.0);
      final copy = original.copyWith(latitude: 36.0);
      expect(copy.latitude, 36.0);
      expect(copy.longitude, 51.0);
    });

    test('changes longitude', () {
      const original = LatLng(latitude: 35.0, longitude: 51.0);
      final copy = original.copyWith(longitude: 52.0);
      expect(copy.latitude, 35.0);
      expect(copy.longitude, 52.0);
    });

    test('no change returns equal copy', () {
      const original = LatLng(latitude: 35.0, longitude: 51.0);
      final copy = original.copyWith();
      expect(copy, equals(original));
    });
  });
}

void expectAssertion(dynamic Function() fn) {
  expect(fn, throwsA(isA<AssertionError>()));
}
