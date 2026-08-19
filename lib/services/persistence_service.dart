import '../domain/app_mode.dart';
import '../domain/lat_lng.dart';
import '../domain/transmission_interval.dart';

/// Service interface for persisting application configuration and state.
///
/// This interface abstracts the storage mechanism so that the
/// application does not depend on a specific storage backend.
///
/// At minimum, persistence is used for:
/// - Server phone number (Client mode)
/// - Transmission interval (Client mode)
/// - Application-scoped UUID (if used)
/// - Last-known state that must survive restarts
///
/// The simplest appropriate storage should be used — SharedPreferences is
/// suitable for key-value configuration. A relational database is not required
/// for the current domain.
abstract class PersistenceService {
  /// Saves the Server phone number for Client mode.
  Future<void> saveServerPhoneNumber(String phoneNumber);

  /// Retrieves the saved Server phone number.
  ///
  /// Returns `null` if no phone number has been saved.
  Future<String?> getServerPhoneNumber();

  /// Saves the transmission interval.
  Future<void> saveTransmissionInterval(TransmissionInterval interval);

  /// Retrieves the saved transmission interval.
  ///
  /// Returns `null` if no interval has been saved.
  Future<TransmissionInterval?> getTransmissionInterval();

  /// Saves the application mode preference.
  ///
  /// If `null` is passed, the mode preference is cleared.
  Future<void> saveMode(AppMode? mode);

  /// Retrieves the saved application mode preference.
  ///
  /// Returns `null` if no mode has been saved.
  Future<AppMode?> getMode();

  /// Saves the application-scoped UUID.
  ///
  /// This identifier is internal to the application and is NOT transmitted
  /// over SMS in the current protocol.
  Future<void> saveAppUuid(String uuid);

  /// Retrieves the saved application UUID.
  ///
  /// Returns `null` if no UUID has been generated yet.
  Future<String?> getAppUuid();

  /// Saves the last known location for Server mode display.
  Future<void> saveLastLocation(LatLng location);

  /// Retrieves the last known location.
  ///
  /// Returns `null` if no location has been saved.
  Future<LatLng?> getLastLocation();

  /// Saves the last successful update timestamp (milliseconds since epoch).
  Future<void> saveLastUpdateTime(int timestampMillis);

  /// Retrieves the last successful update timestamp.
  ///
  /// Returns `null` if no timestamp has been saved.
  Future<int?> getLastUpdateTime();

  /// Clears all persisted data.
  Future<void> clearAll();
}
