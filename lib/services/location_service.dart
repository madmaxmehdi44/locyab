import '../domain/lat_lng.dart';

/// Service interface for acquiring geographic location.
///
/// Implementations may use GPS, network providers, or other location sources.
/// This interface abstracts the platform-specific details so that the
/// rest of the application does not depend on how location is obtained.
abstract class LocationService {
  /// Requests the current location.
  ///
  /// Returns a [Future] that completes with a [LatLng] if successful,
  /// or `null` if location cannot be obtained.
  ///
  /// May throw [LocationServiceException] on unrecoverable errors.
  Future<LatLng?> getCurrentLocation();

  /// A stream of location updates.
  ///
  /// Each update is a [LatLng] representing the current known location.
  /// The stream may emit `null` to indicate location is temporarily unavailable.
  Stream<LatLng?> get locationUpdates;

  /// Checks whether the location service is available.
  ///
  /// Returns `true` if location can be acquired (e.g., GPS is enabled,
  /// permissions are granted), otherwise `false`.
  Future<bool> isAvailable();
}

/// Exception thrown when the location service encounters an error.
class LocationServiceException implements Exception {
  final String message;
  const LocationServiceException(this.message);

  @override
  String toString() => 'LocationServiceException: $message';
}

/// Exception thrown when location permissions are denied.
class LocationPermissionDeniedException implements Exception {
  final String message;
  const LocationPermissionDeniedException([this.message =
      'Location permission was denied by the user']);

  @override
  String toString() => 'LocationPermissionDeniedException: $message';
}
