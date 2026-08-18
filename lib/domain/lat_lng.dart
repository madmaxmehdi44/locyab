import 'package:flutter/foundation.dart';

/// Geographic coordinate pair — immutable value object.
///
/// Latitude must be in [-90, 90]; longitude in [-180, 180].
@immutable
class LatLng {
  const LatLng({
    required this.latitude,
    required this.longitude,
  })  : assert(latitude >= -90 && latitude <= 90,
            'Latitude must be in [-90, 90], got $latitude'),
        assert(longitude >= -180 && longitude <= 180,
            'Longitude must be in [-180, 180], got $longitude');

  final double latitude;
  final double longitude;

  LatLng copyWith({
    double? latitude,
    double? longitude,
  }) {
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
class CoordinateParseResult {
  const CoordinateParseResult({
    this.value,
    this.error,
  });

  final LatLng? value;
  final String? error;

  bool get isSuccess => value != null && error == null;
  bool get isFailure => value == null && error != null;

  static const CoordinateParseResult success =
      CoordinateParseResult(value: null, error: null);

  static CoordinateParseResult failure(String error) =>
      CoordinateParseResult(error: error);

  static CoordinateParseResult ok(LatLng value) =>
      CoordinateParseResult(value: value);
}
