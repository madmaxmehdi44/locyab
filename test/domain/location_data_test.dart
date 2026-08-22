import 'package:flutter_test/flutter_test.dart';
import 'package:locyab/domain/location_data.dart';
import 'package:locyab/domain/lat_lng.dart';
import 'package:locyab/domain/message_formatter.dart';

void main() {
  group('LocationState', () {
    test('has all expected states', () {
      expect(LocationState.values, hasLength(5));
      expect(LocationState.values, contains(LocationState.none));
      expect(LocationState.values, contains(LocationState.available));
      expect(LocationState.values, contains(LocationState.stale));
      expect(LocationState.values, contains(LocationState.updating));
      expect(LocationState.values, contains(LocationState.failed));
    });

    test('each state has a display name', () {
      for (final state in LocationState.values) {
        expect(state.displayName, isNotEmpty);
      }
    });

    test('none display name', () {
      expect(LocationState.none.displayName, equals('No location'));
    });

    test('available display name', () {
      expect(LocationState.available.displayName, equals('Location available'));
    });

    test('updating display name', () {
      expect(LocationState.updating.displayName, equals('Updating location'));
    });
  });

  group('LocationData', () {
    group('none', () {
      test('creates with none state', () {
        expect(LocationData.none.state, equals(LocationState.none));
      });

      test('has no coordinates', () {
        expect(LocationData.none.coordinates, isNull);
      });

      test('has message', () {
        expect(LocationData.none.message, isNotNull);
        expect(LocationData.none.message, contains('No location'));
      });

      test('isValid is false', () {
        expect(LocationData.none.isValid, isFalse);
      });

      test('hasCoordinates is false', () {
        expect(LocationData.none.hasCoordinates, isFalse);
      });

      test('isTerminal is false (none is not terminal)', () {
        // none is not terminal — it means we haven't tried yet
        expect(LocationData.none.isTerminal, isFalse);
      });
    });

    group('available', () {
      test('creates with available state', () {
        final location = LocationData.available(
          const LatLng(latitude: 35.7, longitude: 51.3),
        );
        expect(location.state, equals(LocationState.available));
      });

      test('has coordinates', () {
        final location = LocationData.available(
          const LatLng(latitude: 35.7, longitude: 51.3),
        );
        expect(location.coordinates, isNotNull);
        expect(location.coordinates!.latitude, closeTo(35.7, 0.01));
      });

      test('isValid is true', () {
        final location = LocationData.available(
          const LatLng(latitude: 35.7, longitude: 51.3),
        );
        expect(location.isValid, isTrue);
      });

      test('hasCoordinates is true', () {
        final location = LocationData.available(
          const LatLng(latitude: 35.7, longitude: 51.3),
        );
        expect(location.hasCoordinates, isTrue);
      });

      test('isTerminal is true', () {
        final location = LocationData.available(
          const LatLng(latitude: 35.7, longitude: 51.3),
        );
        expect(location.isTerminal, isTrue);
      });

      test('sets timestamp', () {
        final location = LocationData.available(
          const LatLng(latitude: 35.7, longitude: 51.3),
        );
        expect(location.timestamp, isNotNull);
      });

      test('accepts custom message', () {
        final location = LocationData.available(
          const LatLng(latitude: 35.7, longitude: 51.3),
          message: 'Custom message',
        );
        expect(location.message, equals('Custom message'));
      });
    });

    group('stale', () {
      test('creates with stale state', () {
        final location = LocationData.stale(
          const LatLng(latitude: 35.7, longitude: 51.3),
        );
        expect(location.state, equals(LocationState.stale));
      });

      test('has coordinates', () {
        final location = LocationData.stale(
          const LatLng(latitude: 35.7, longitude: 51.3),
        );
        expect(location.hasCoordinates, isTrue);
      });

      test('isValid is false', () {
        final location = LocationData.stale(
          const LatLng(latitude: 35.7, longitude: 51.3),
        );
        expect(location.isValid, isFalse);
      });

      test('isTerminal is true', () {
        final location = LocationData.stale(
          const LatLng(latitude: 35.7, longitude: 51.3),
        );
        expect(location.isTerminal, isTrue);
      });
    });

    group('updating', () {
      test('creates with updating state', () {
        final location = LocationData.updating();
        expect(location.state, equals(LocationState.updating));
      });

      test('has no coordinates', () {
        final location = LocationData.updating();
        expect(location.coordinates, isNull);
      });

      test('isValid is false', () {
        final location = LocationData.updating();
        expect(location.isValid, isFalse);
      });

      test('hasCoordinates is false', () {
        final location = LocationData.updating();
        expect(location.hasCoordinates, isFalse);
      });

      test('isTerminal is false (in progress)', () {
        final location = LocationData.updating();
        expect(location.isTerminal, isFalse);
      });

      test('accepts custom message', () {
        final location = LocationData.updating(message: 'Getting GPS fix...');
        expect(location.message, equals('Getting GPS fix...'));
      });
    });

    group('failed', () {
      test('creates with failed state', () {
        final location = LocationData.failed();
        expect(location.state, equals(LocationState.failed));
      });

      test('has no coordinates', () {
        final location = LocationData.failed();
        expect(location.coordinates, isNull);
      });

      test('isValid is false', () {
        final location = LocationData.failed();
        expect(location.isValid, isFalse);
      });

      test('isTerminal is true', () {
        final location = LocationData.failed();
        expect(location.isTerminal, isTrue);
      });

      test('accepts custom message', () {
        final location = LocationData.failed(message: 'GPS timeout');
        expect(location.message, equals('GPS timeout'));
      });
    });

    group('equality', () {
      test('equal instances are equal', () {
        final ts = DateTime.now();
        final a = LocationData.available(
          const LatLng(latitude: 35.7, longitude: 51.3),
          timestamp: ts,
        );
        final b = LocationData.available(
          const LatLng(latitude: 35.7, longitude: 51.3),
          timestamp: ts,
        );
        expect(a, equals(b));
      });

      test('different states are not equal', () {
        final a = LocationData.available(
          const LatLng(latitude: 35.7, longitude: 51.3),
        );
        final b = LocationData.failed();
        expect(a, isNot(equals(b)));
      });

      test('different coordinates are not equal', () {
        final a = LocationData.available(
          const LatLng(latitude: 35.7, longitude: 51.3),
        );
        final b = LocationData.available(
          const LatLng(latitude: 36.0, longitude: 51.3),
        );
        expect(a, isNot(equals(b)));
      });
    });

    group('transitions', () {
      test('none -> available', () {
        const none = LocationData.none;
        final available = LocationData.available(
          const LatLng(latitude: 35.7, longitude: 51.3),
        );
        expect(none.state, equals(LocationState.none));
        expect(available.state, equals(LocationState.available));
      });

      test('updating -> available', () {
        final updating = LocationData.updating();
        final available = LocationData.available(
          const LatLng(latitude: 35.7, longitude: 51.3),
        );
        expect(updating.isTerminal, isFalse);
        expect(available.isTerminal, isTrue);
      });

      test('available -> stale preserves coordinates', () {
        final available = LocationData.available(
          const LatLng(latitude: 35.7, longitude: 51.3),
        );
        final stale = LocationData.stale(
          const LatLng(latitude: 35.7, longitude: 51.3),
        );
        expect(stale.hasCoordinates, isTrue);
        expect(
          stale.coordinates!.latitude,
          equals(available.coordinates!.latitude),
        );
      });
    });

    group('integration with SMS payload', () {
      test('available location produces valid SMS payload', () {
        final location = LocationData.available(
          const LatLng(latitude: 35.721903, longitude: 51.334812),
        );
        expect(location.coordinates, isNotNull);
        final payload = formatLocationForSms(location.coordinates!);
        expect(payload, equals('35.721903,51.334812'));
      });

      test('stale location also produces valid SMS payload', () {
        final location = LocationData.stale(
          const LatLng(latitude: 35.721903, longitude: 51.334812),
        );
        expect(location.hasCoordinates, isTrue);
        final payload = formatLocationForSms(location.coordinates!);
        expect(payload, equals('35.721903,51.334812'));
      });

      test('none location has no coordinates to format', () {
        expect(LocationData.none.hasCoordinates, isFalse);
      });
    });
  });
}
