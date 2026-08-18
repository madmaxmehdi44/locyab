import 'package:flutter_test/flutter_test.dart';
import 'package:locyab/domain/location_data.dart';
import 'package:locyab/domain/lat_lng.dart';

void main() {
  group('LocationData', () {
    test('none state has no coordinates', () {
      expect(LocationData.none.state, equals(LocationState.none));
      expect(LocationData.none.coordinates, isNull);
      expect(LocationData.none.message, isNull);
    });

    test('valid state has coordinates', () {
      final location = LocationData.valid(
        const LatLng(latitude: 35.0, longitude: 51.0),
      );
      expect(location.state, equals(LocationState.valid));
      expect(location.coordinates, isNotNull);
      expect(location.message, isNull);
    });

    test('stale state has coordinates and optional message', () {
      final location = LocationData.stale(
        const LatLng(latitude: 35.0, longitude: 51.0),
        message: 'Stale data',
      );
      expect(location.state, equals(LocationState.stale));
      expect(location.coordinates, isNotNull);
      expect(location.message, equals('Stale data'));
    });

    test('updating state has no coordinates', () {
      final location = LocationData.updating(
        message: 'Acquiring GPS...',
      );
      expect(location.state, equals(LocationState.updating));
      expect(location.coordinates, isNull);
      expect(location.message, equals('Acquiring GPS...'));
    });

    test('failed state has no coordinates', () {
      final location = LocationData.failed(
        message: 'GPS timeout',
      );
      expect(location.state, equals(LocationState.failed));
      expect(location.coordinates, isNull);
      expect(location.message, equals('GPS timeout'));
    });

    test('equality', () {
      final a = LocationData.valid(
        const LatLng(latitude: 35.0, longitude: 51.0),
      );
      final b = LocationData.valid(
        const LatLng(latitude: 35.0, longitude: 51.0),
      );
      expect(a, equals(b));
    });

    test('different states are not equal', () {
      final valid = LocationData.valid(
        const LatLng(latitude: 35.0, longitude: 51.0),
      );
      final failed = LocationData.failed(message: 'error');
      expect(valid, isNot(equals(failed)));
    });
  });

  group('LocationState', () {
    test('has all expected states', () {
      expect(LocationState.values, contains(LocationState.none));
      expect(LocationState.values, contains(LocationState.valid));
      expect(LocationState.values, contains(LocationState.stale));
      expect(LocationState.values, contains(LocationState.updating));
      expect(LocationState.values, contains(LocationState.failed));
      expect(LocationState.values.length, equals(5));
    });
  });
}
