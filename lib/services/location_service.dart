import '../domain/lat_lng.dart';

/// Service interface for acquiring the device's geographic location.
///
/// Implementations:
/// - [GeolocatorLocationService] (real implementation using geolocator)
/// - Mock implementations for testing
///
/// This interface separates location acquisition from the rest of the application.
/// GPS acquisition and SMS transmission are independent concerns and must
/// remain separately testable per AGENTS.md §4.
abstract class LocationService {
  /// Requests the current geographic location.
  ///
  /// Returns a [LatLng] if successful, or throws an exception on failure.
  ///
  /// May throw [LocationServiceException] if location is unavailable,
  /// permissions are denied, or GPS is disabled.
  Future<LatLng> getCurrentLocation();

  /// Returns whether the location service is available (GPS enabled,
  /// permissions granted, provider accessible).
  Future<bool> isAvailable();

  /// Returns the last known location, if any, without initiating a new request.
  ///
  /// Returns `null` if no cached location is available.
  Future<LatLng?> getLastKnownLocation();
}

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

  /// GPS or location provider is disabled.
  providerDisabled,

  /// Location request timed out.
  timeout,

  /// Location is unavailable (e.g., indoors, no satellite view).
  unavailable,
}
