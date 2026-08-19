import 'package:shared_preferences/shared_preferences.dart';
import '../domain/app_mode.dart';
import '../domain/lat_lng.dart';
import '../domain/transmission_interval.dart';
import 'persistence_service.dart';

/// Concrete persistence implementation using SharedPreferences.
///
/// This is the simplest durable storage appropriate for Locyab's current
/// configuration/state needs — key-value pairs for mode, phone number,
/// transmission interval, app UUID, and last-known location/timestamp.
///
/// The implementation is isolated from domain models and UI. Platform-specific
/// storage details (SharedPreferences) are confined to this file.
///
/// For testing, inject a [SharedPreferences] instance via the constructor so
/// tests can use a mock without requiring a real Android device.
class SharedPreferencesPersistenceService implements PersistenceService {
  /// The SharedPreferences instance used for all storage operations.
  final SharedPreferences _prefs;

  /// Storage key for the Server phone number.
  static const String _keyServerPhoneNumber = 'server_phone_number';

  /// Storage key for the transmission interval (stored as integer seconds).
  static const String _keyTransmissionInterval = 'transmission_interval';

  /// Storage key for the application mode (stored as string name).
  static const String _keyMode = 'app_mode';

  /// Storage key for the application-scoped UUID.
  static const String _keyAppUuid = 'app_uuid';

  /// Storage key for the last known latitude.
  static const String _keyLastLatitude = 'last_location_lat';

  /// Storage key for the last known longitude.
  static const String _keyLastLongitude = 'last_location_lng';

  /// Storage key for the last successful update timestamp (milliseconds since epoch).
  static const String _keyLastUpdateTime = 'last_update_time';

  /// Creates a persistence service backed by the given [SharedPreferences] instance.
  ///
  /// This constructor is designed for testability — tests can pass a mocked or
  /// in-memory [SharedPreferences] implementation.
  const SharedPreferencesPersistenceService(this._prefs);

  @override
  Future<void> saveServerPhoneNumber(String phoneNumber) async {
    await _prefs.setString(_keyServerPhoneNumber, phoneNumber);
  }

  @override
  Future<String?> getServerPhoneNumber() async {
    return _prefs.getString(_keyServerPhoneNumber);
  }

  @override
  Future<void> saveTransmissionInterval(TransmissionInterval interval) async {
    await _prefs.setInt(_keyTransmissionInterval, interval.seconds);
  }

  @override
  Future<TransmissionInterval?> getTransmissionInterval() async {
    final seconds = _prefs.getInt(_keyTransmissionInterval);
    if (seconds == null) {
      return null;
    }
    // Safely handle corrupted/in-range values.
    return TransmissionInterval.tryCreate(seconds);
  }

  @override
  Future<void> saveMode(AppMode? mode) async {
    if (mode == null) {
      await _prefs.remove(_keyMode);
    } else {
      await _prefs.setString(_keyMode, mode.name);
    }
  }

  @override
  Future<AppMode?> getMode() async {
    final modeName = _prefs.getString(_keyMode);
    if (modeName == null) {
      return null;
    }
    // Safely handle corrupted mode values.
    return AppMode.values.where((m) => m.name == modeName).firstOrNull;
  }

  @override
  Future<void> saveAppUuid(String uuid) async {
    await _prefs.setString(_keyAppUuid, uuid);
  }

  @override
  Future<String?> getAppUuid() async {
    return _prefs.getString(_keyAppUuid);
  }

  @override
  Future<void> saveLastLocation(LatLng location) async {
    await _prefs.setDouble(_keyLastLatitude, location.latitude);
    await _prefs.setDouble(_keyLastLongitude, location.longitude);
  }

  @override
  Future<LatLng?> getLastLocation() async {
    final lat = _prefs.getDouble(_keyLastLatitude);
    final lng = _prefs.getDouble(_keyLastLongitude);
    if (lat == null || lng == null) {
      return null;
    }
    // Validate range to handle corrupted values.
    final location = LatLng(latitude: lat, longitude: lng);
    return location;
  }

  @override
  Future<void> saveLastUpdateTime(int timestampMillis) async {
    await _prefs.setInt(_keyLastUpdateTime, timestampMillis);
  }

  @override
  Future<int?> getLastUpdateTime() async {
    return _prefs.getInt(_keyLastUpdateTime);
  }

  @override
  Future<void> clearAll() async {
    await _prefs.remove(_keyServerPhoneNumber);
    await _prefs.remove(_keyTransmissionInterval);
    await _prefs.remove(_keyMode);
    await _prefs.remove(_keyAppUuid);
    await _prefs.remove(_keyLastLatitude);
    await _prefs.remove(_keyLastLongitude);
    await _prefs.remove(_keyLastUpdateTime);
  }
}
