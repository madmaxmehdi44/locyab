import 'package:flutter/foundation.dart';

/// Geographic coordinate pair — immutable value object.
///
/// Latitude must be in [-90, 90]; longitude in [-180, 180].
@immutable
class LatLng {
  const LatLng({required this.latitude, required this.longitude})
    : assert(
        latitude >= -90 && latitude <= 90,
        'Latitude must be in [-90, 90], got $latitude',
      ),
      assert(
        longitude >= -180 && longitude <= 180,
        'Longitude must be in [-180, 180], got $longitude',
      );

  /// Latitude in degrees.
  final double latitude;

  /// Longitude in degrees.
  final double longitude;

  /// Returns a copy with the given fields replaced.
  LatLng copyWith({double? latitude, double? longitude}) {
    return LatLng(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! LatLng) return false;
    return latitude == other.latitude && longitude == other.longitude;
  }

  @override
  int get hashCode => Object.hash(latitude, longitude);

  @override
  String toString() => 'LatLng($latitude, $longitude)';
}

/// Result of parsing a coordinate string.
@immutable
class CoordinateParseResult {
  const CoordinateParseResult({this.value, this.error});

  /// The parsed [LatLng] if successful, otherwise `null`.
  final LatLng? value;

  /// An error message if parsing failed, otherwise `null`.
  final String? error;

  /// Whether parsing succeeded (no error).
  bool get isSuccess => error == null;

  /// Whether parsing failed (error present).
  bool get isFailure => error != null;

  /// A sentinel success with no value — used as default/empty result.
  static const CoordinateParseResult success = CoordinateParseResult(
    value: null,
    error: null,
  );

  /// Creates a failure result.
  static CoordinateParseResult failure(String error) =>
      CoordinateParseResult(error: error);

  /// Creates a success result with a value.
  static CoordinateParseResult ok(LatLng value) =>
      CoordinateParseResult(value: value);
}
