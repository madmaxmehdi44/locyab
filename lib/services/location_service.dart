import '../domain/location_data.dart';
import '../domain/lat_lng.dart';

/// Application-level location service interface.
///
/// This interface abstracts all location acquisition behavior so the rest of
/// the application never depends directly on a Flutter GPS package.
///
/// The concrete implementation (currently [GeolocatorLocationService]) wraps
/// the geolocator package and is confined to the services layer.
///
/// All coordinates flowing through this service are validated by the existing
/// [LatLng] value object — invalid coordinates cannot enter application state.
abstract class LocationService {
  // -----------------------------------------------------------------------
  // Permission handling
  // -----------------------------------------------------------------------

  /// Returns the current location permission status.
  ///
  /// This is an application-level abstraction. The concrete implementation
  /// maps platform-specific permission states to [PermissionState].
  ///
  /// Does NOT open the system permission dialog — see [requestPermission].
  Future<PermissionState> getPermissionState();

  /// Requests location permission from the user.
  ///
  /// Returns the resulting [PermissionState] after the request completes
  /// (or is dismissed).
  ///
  /// On Android this triggers the system runtime permission dialog.
  /// On iOS this triggers the system permission prompt.
  ///
  /// This method should be called before any location acquisition attempt.
  /// The application should handle each possible returned state explicitly.
  Future<PermissionState> requestPermission();

  /// Returns whether the user can be prompted for permission again.
  ///
  /// Returns `false` when permission has been permanently denied (Android
  /// "Don't ask again" or iOS "Never"). In that case the application must
  /// direct the user to system settings.
  Future<bool> canRequestPermission();

  /// Opens the system settings page for this application.
  ///
  /// Used when permission is permanently denied and the user must manually
  /// enable it in system settings.
  Future<bool> openAppSettings();

  // -----------------------------------------------------------------------
  // Location service availability
  // -----------------------------------------------------------------------

  /// Returns whether the device's location service (GPS) is enabled.
  ///
  /// Returns `true` when GPS/location is turned on at the system level.
  /// Returns `false` when the user has disabled location services entirely.
  ///
  /// This is independent of application permission — a user can grant
  /// permission but have GPS turned off.
  Future<bool> isLocationServiceEnabled();

  /// Returns whether the location service is usable for acquisition.
  ///
  /// Combines:
  /// - location service enabled (GPS on)
  /// - application permission granted
  ///
  /// Returns `false` if either condition is not met.
  ///
  /// This is the gate check before calling [getCurrentLocation].
  Future<bool> isAvailable();

  // -----------------------------------------------------------------------
  // Position acquisition
  // -----------------------------------------------------------------------

  /// Acquires the current geographic location.
  ///
  /// Returns a [LatLng] if successful.
  ///
  /// Throws [LocationServiceException] with an appropriate [LocationServiceErrorType]
  /// when location cannot be acquired:
  /// - [LocationServiceErrorType.permissionDenied] — permission not granted
  /// - [LocationServiceErrorType.providerDisabled] — GPS/location service off
  /// - [LocationServiceErrorType.timeout] — acquisition timed out
  /// - [LocationServiceErrorType.unavailable] — no provider available (indoors, etc.)
  ///
  /// The returned coordinates are guaranteed to be in valid range because
  /// [LatLng] enforces [-90, 90] latitude and [-180, 180] longitude.
  Future<LatLng> getCurrentLocation();

  /// Returns the last known location without initiating a new request.
  ///
  /// Returns a [LatLng] if a cached location exists and is usable.
  /// Returns `null` if no cached location is available.
  ///
  /// The cached location may be stale — callers should check staleness
  /// based on the timestamp if needed.
  Future<LatLng?> getLastKnownLocation();

  // -----------------------------------------------------------------------
  // Continuous location stream
  // -----------------------------------------------------------------------

  /// Returns a stream of location updates.
  ///
  /// Each emitted value is a [LocationData] snapshot representing the
  /// current location state. The stream emits:
  ///
  /// - [LocationData.updating] when an update is in progress
  /// - [LocationData.available] with valid coordinates
  /// - [LocationData.stale] with coordinates that may be outdated
  /// - [LocationData.failed] when an update fails
  ///
  /// The stream stays open until the caller cancels the subscription.
  ///
  /// Calling this method does NOT automatically start updates — the stream
  /// emits only when the underlying platform provides updates or when
  /// the service actively polls.
  ///
  /// To stop receiving updates, cancel the subscription:
  ///
  /// ```dart
  /// final subscription = locationService.getPositionStream().listen(...);
  /// subscription.cancel();
  /// ```
  ///
  /// Throws [LocationServiceException] if the service cannot start a stream
  /// (e.g., permission denied, GPS disabled).
  Stream<LocationData> getPositionStream();
}

// -----------------------------------------------------------------------
// Permission states
// -----------------------------------------------------------------------

/// The application-level location permission state.
///
/// This is NOT a 1:1 mapping to platform permissions — it represents what
/// the application needs to know to make UI decisions.
enum PermissionState {
  /// Permission has not been requested yet.
  /// The app may request it.
  notDetermined,

  /// Permission has been granted (while-in-use or always).
  /// Location acquisition is allowed.
  granted,

  /// Permission has been denied by the user.
  /// The app may re-request (the dialog can be shown again).
  denied,

  /// Permission has been permanently denied.
  /// The system dialog will NOT appear again — the user must go to
  /// system settings to enable location access.
  permanentlyDenied,

  /// The location service (GPS) is disabled at the system level.
  /// Permission may be granted, but no location is available.
  serviceDisabled,

  /// The permission state could not be determined.
  /// This is unusual but can happen on some platforms/configurations.
  unknown,
}

// -----------------------------------------------------------------------
// Errors
// -----------------------------------------------------------------------

/// Exception thrown when the location service encounters an error.
class LocationServiceException implements Exception {
  final String message;
  final LocationServiceErrorType type;

  const LocationServiceException(
    this.message, {
    this.type = LocationServiceErrorType.unknown,
  });

  @override
  String toString() => 'LocationServiceException: $message';
}

/// Categories of location service errors.
enum LocationServiceErrorType {
  /// Generic unknown error.
  unknown,

  /// Location permissions have been denied by the user.
  permissionDenied,

  /// Location permission has been permanently denied.
  permissionPermanentlyDenied,

  /// GPS or location provider is disabled.
  providerDisabled,

  /// Location request timed out.
  timeout,

  /// Location is unavailable (e.g., indoors, no satellite view).
  unavailable,

  /// Location service stream could not be started.
  streamUnavailable,
}
