import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:locyab/services/shared_preferences_persistence.dart';
import 'package:locyab/domain/app_mode.dart';
import 'package:locyab/domain/lat_lng.dart';
import 'package:locyab/domain/transmission_interval.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  late SharedPreferencesPersistenceService service;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    service = SharedPreferencesPersistenceService(prefs);
  });

  group('first-run / default values', () {
    test('getServerPhoneNumber returns null when never saved', () async {
      expect(await service.getServerPhoneNumber(), isNull);
    });
    test('getTransmissionInterval returns null when never saved', () async {
      expect(await service.getTransmissionInterval(), isNull);
    });
    test('getMode returns null when never saved', () async {
      expect(await service.getMode(), isNull);
    });
    test('getAppUuid returns null when never saved', () async {
      expect(await service.getAppUuid(), isNull);
    });
    test('getLastLocation returns null when never saved', () async {
      expect(await service.getLastLocation(), isNull);
    });
    test('getLastUpdateTime returns null when never saved', () async {
      expect(await service.getLastUpdateTime(), isNull);
    });
  });

  group('Server phone number persistence', () {
    test('save then load returns the same value', () async {
      await service.saveServerPhoneNumber('+123****7890');
      expect(await service.getServerPhoneNumber(), '+123****7890');
    });
    test('overwriting replaces previous value', () async {
      await service.saveServerPhoneNumber('+111****1111');
      await service.saveServerPhoneNumber('+222****2222');
      expect(await service.getServerPhoneNumber(), '+222****2222');
    });
    test('empty string is stored and retrieved', () async {
      await service.saveServerPhoneNumber('');
      expect(await service.getServerPhoneNumber(), '');
    });
  });

  group('transmission interval persistence', () {
    test('save then load returns the same interval', () async {
      await service.saveTransmissionInterval(
        const TransmissionInterval(seconds: 600),
      );
      final result = await service.getTransmissionInterval();
      expect(result, isNotNull);
      expect(result!.seconds, 600);
    });
    test('default interval persists correctly', () async {
      await service.saveTransmissionInterval(
        const TransmissionInterval(seconds: 300),
      );
      final result = await service.getTransmissionInterval();
      expect(result, isNotNull);
      expect(result!.seconds, 300);
    });
    test('minimum boundary interval persists', () async {
      await service.saveTransmissionInterval(
        const TransmissionInterval(seconds: 60),
      );
      final result = await service.getTransmissionInterval();
      expect(result, isNotNull);
      expect(result!.seconds, 60);
    });
    test('maximum boundary interval persists', () async {
      await service.saveTransmissionInterval(
        const TransmissionInterval(seconds: 86400),
      );
      final result = await service.getTransmissionInterval();
      expect(result, isNotNull);
      expect(result!.seconds, 86400);
    });
    test('returns null after clearAll', () async {
      await service.saveTransmissionInterval(
        const TransmissionInterval(seconds: 900),
      );
      await service.clearAll();
      expect(await service.getTransmissionInterval(), isNull);
    });
  });

  group('transmission interval — corrupted / invalid stored values', () {
    test('returns null for stored value below minimum', () async {
      await prefs.setInt('transmission_interval', 30);
      expect(await service.getTransmissionInterval(), isNull);
    });
    test('returns null for stored value above maximum', () async {
      await prefs.setInt('transmission_interval', 90000);
      expect(await service.getTransmissionInterval(), isNull);
    });
    test('returns null when stored value is missing (key removed)', () async {
      await prefs.remove('transmission_interval');
      expect(await service.getTransmissionInterval(), isNull);
    });
  });

  group('mode persistence', () {
    test('save Client mode then load returns Client', () async {
      await service.saveMode(AppMode.client);
      expect(await service.getMode(), AppMode.client);
    });
    test('save Server mode then load returns Server', () async {
      await service.saveMode(AppMode.server);
      expect(await service.getMode(), AppMode.server);
    });
    test('save null clears the mode', () async {
      await service.saveMode(AppMode.client);
      await service.saveMode(null);
      expect(await service.getMode(), isNull);
    });
    test('overwriting mode replaces previous', () async {
      await service.saveMode(AppMode.client);
      await service.saveMode(AppMode.server);
      expect(await service.getMode(), AppMode.server);
    });
    test('returns null after clearAll', () async {
      await service.saveMode(AppMode.client);
      await service.clearAll();
      expect(await service.getMode(), isNull);
    });
  });

  group('mode — corrupted / invalid stored values', () {
    test('returns null for unrecognized mode string', () async {
      await prefs.setString('app_mode', 'invalid_mode');
      expect(await service.getMode(), isNull);
    });
    test('returns null when mode key is missing', () async {
      await prefs.remove('app_mode');
      expect(await service.getMode(), isNull);
    });
  });

  group('app UUID persistence', () {
    test('save then load returns the same UUID', () async {
      const uuid = '550e8400-e29b-41d4-a716-446655440000';
      await service.saveAppUuid(uuid);
      expect(await service.getAppUuid(), uuid);
    });
    test('overwriting UUID replaces previous', () async {
      await service.saveAppUuid('first-uuid');
      await service.saveAppUuid('second-uuid');
      expect(await service.getAppUuid(), 'second-uuid');
    });
    test('returns null after clearAll', () async {
      await service.saveAppUuid('some-uuid');
      await service.clearAll();
      expect(await service.getAppUuid(), isNull);
    });
  });

  group('last location persistence', () {
    test('save then load returns the same coordinates', () async {
      await service.saveLastLocation(
        const LatLng(latitude: 35.721903, longitude: 51.334812),
      );
      final result = await service.getLastLocation();
      expect(result, isNotNull);
      expect(result!.latitude, closeTo(35.721903, 0.000001));
      expect(result.longitude, closeTo(51.334812, 0.000001));
    });
    test('returns null after clearAll', () async {
      await service.saveLastLocation(
        const LatLng(latitude: 10.0, longitude: 20.0),
      );
      await service.clearAll();
      expect(await service.getLastLocation(), isNull);
    });
    test('lat only stored returns null (incomplete data)', () async {
      await prefs.setDouble('last_location_lat', 45.0);
      expect(await service.getLastLocation(), isNull);
    });
  });

  group('last update time persistence', () {
    test('save then load returns the same timestamp', () async {
      final now = DateTime.now().millisecondsSinceEpoch;
      await service.saveLastUpdateTime(now);
      expect(await service.getLastUpdateTime(), now);
    });
    test('returns null after clearAll', () async {
      await service.saveLastUpdateTime(1234567890);
      await service.clearAll();
      expect(await service.getLastUpdateTime(), isNull);
    });
  });

  group('clearAll', () {
    test('clears server phone number', () async {
      await service.saveServerPhoneNumber('+123****7890');
      await service.clearAll();
      expect(await service.getServerPhoneNumber(), isNull);
    });
    test('clears transmission interval', () async {
      await service.saveTransmissionInterval(
        const TransmissionInterval(seconds: 600),
      );
      await service.clearAll();
      expect(await service.getTransmissionInterval(), isNull);
    });
    test('clears mode', () async {
      await service.saveMode(AppMode.client);
      await service.clearAll();
      expect(await service.getMode(), isNull);
    });
    test('clears app UUID', () async {
      await service.saveAppUuid('test-uuid');
      await service.clearAll();
      expect(await service.getAppUuid(), isNull);
    });
    test('clears last location', () async {
      await service.saveLastLocation(
        const LatLng(latitude: 50.0, longitude: 10.0),
      );
      await service.clearAll();
      expect(await service.getLastLocation(), isNull);
    });
    test('clears last update time', () async {
      await service.saveLastUpdateTime(999999);
      await service.clearAll();
      expect(await service.getLastUpdateTime(), isNull);
    });
    test('clears all keys at once', () async {
      await service.saveServerPhoneNumber('+111****1111');
      await service.saveTransmissionInterval(
        const TransmissionInterval(seconds: 600),
      );
      await service.saveMode(AppMode.server);
      await service.saveAppUuid('uuid-123');
      await service.saveLastLocation(
        const LatLng(latitude: 35.0, longitude: 55.0),
      );
      await service.saveLastUpdateTime(555555);
      await service.clearAll();
      expect(await service.getServerPhoneNumber(), isNull);
      expect(await service.getTransmissionInterval(), isNull);
      expect(await service.getMode(), isNull);
      expect(await service.getAppUuid(), isNull);
      expect(await service.getLastLocation(), isNull);
      expect(await service.getLastUpdateTime(), isNull);
    });
  });

  group('end-to-end: Client configuration flow', () {
    test('complete Client configuration round-trip', () async {
      await service.saveMode(AppMode.client);
      await service.saveServerPhoneNumber('+987****3210');
      await service.saveTransmissionInterval(
        const TransmissionInterval(seconds: 900),
      );
      await service.saveAppUuid('abc-123-def');
      expect(await service.getMode(), AppMode.client);
      expect(await service.getServerPhoneNumber(), '+987****3210');
      final interval = await service.getTransmissionInterval();
      expect(interval, isNotNull);
      expect(interval!.seconds, 900);
      expect(await service.getAppUuid(), 'abc-123-def');
    });
  });

  group('end-to-end: Server configuration flow', () {
    test('complete Server configuration round-trip', () async {
      await service.saveMode(AppMode.server);
      await service.saveLastLocation(
        const LatLng(latitude: 35.721903, longitude: 51.334812),
      );
      await service.saveLastUpdateTime(1700000000000);
      expect(await service.getMode(), AppMode.server);
      final location = await service.getLastLocation();
      expect(location, isNotNull);
      expect(location!.latitude, closeTo(35.721903, 0.000001));
      expect(await service.getLastUpdateTime(), 1700000000000);
    });
  });

  group('transmission interval round-trip fidelity', () {
    test('interval value is preserved exactly', () async {
      for (final seconds in [60, 300, 600, 3600, 3660, 86400]) {
        await service.saveTransmissionInterval(
          TransmissionInterval(seconds: seconds),
        );
        final loaded = await service.getTransmissionInterval();
        expect(loaded, isNotNull);
        expect(loaded!.seconds, seconds);
      }
    });
  });
}
