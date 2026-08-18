import '../domain/lat_lng.dart';
import '../domain/app_mode.dart';

/// Service interface for persisting application configuration and state.
///
/// This interface abstracts the storage mechanism so that the
/// application does not depend on a specific storage backend.
abstract class PersistenceService {
  /// Saves the Server phone number for Client mode.
  Future<void> saveServerPhoneNumber(String phoneNumber);

  /// Retrieves the saved Server phone number.
  ///
  /// Returns `null` if no phone number has been saved.
  Future<String?> getServerPhoneNumber();

  /// Saves the transmission interval.
  Future<void> saveTransmissionInterval(int seconds);

  /// Retrieves the saved transmission interval.
  ///
  /// Returns `null` if no interval has been saved.
  Future<int?> getTransmissionIntervalSeconds();

  /// Saves the application mode preference.
  ///
  /// If [mode] is `null`, the preference is cleared and the user will
  /// be prompted to choose a mode at next startup.
  Future<void> saveMode(AppMode? mode);

  /// Retrieves the saved application mode preference.
  Future<AppMode?> getMode();

  /// Saves the application-scoped UUID.
  ///
  /// This UUID is generated locally and persisted for identification
  /// purposes within the application. It is NOT transmitted over SMS
  /// in the current protocol.
  Future<void> saveAppUuid(String uuid);

  /// Retrieves the saved application UUID.
  ///
  /// Returns `null` if no UUID has been generated yet.
  Future<String?> getAppUuid();

  /// Saves the last-known location for the Server mode.
  Future<void> saveLastLocation(LatLng location);

  /// Retrieves the last-known location for the Server mode.
  Future<LatLng?> getLastLocation();

  /// Clears all persisted data.
  ///
  /// Use with caution — this removes all configuration and state.
  Future<void> clearAll();
}
