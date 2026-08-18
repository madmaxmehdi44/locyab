import 'package:flutter/foundation.dart';
import 'lat_lng.dart';

/// Represents the state of a location in the application.
enum LocationState {
  /// No location available.
  none,
  /// Valid location available.
  valid,
  /// Location is stale.
  stale,
  /// Update in progress.
  updating,
  /// Update failed.
  failed,
}

/// Current location state with coordinates.
@immutable
class LocationData {
  const LocationData({
    required this.state,
    this.coordinates,
    this.message,
  });

  final LocationState state;
  final LatLng? coordinates;
  final String? message;

  static const LocationData none = LocationData._(
    state: LocationState.none,
    coordinates: null,
    message: null,
  );

  static LocationData valid(LatLng coordinates) => LocationData._(
        state: LocationState.valid,
        coordinates: coordinates,
        message: null,
      );

  static LocationData stale(LatLng coordinates, {String? message}) =>
      LocationData._(
        state: LocationState.stale,
        coordinates: coordinates,
        message: message,
      );

  static LocationData updating({String? message}) => LocationData._(
        state: LocationState.updating,
        coordinates: null,
        message: message,
      );

  static LocationData failed({String? message}) => LocationData._(
        state: LocationState.failed,
        coordinates: null,
        message: message,
      );

  const LocationData._({
    required this.state,
    this.coordinates,
    this.message,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! LocationData) return false;
    return state == other.state &&
        coordinates == other.coordinates &&
        message == other.message;
  }

  @override
  int get hashCode => Object.hash(state, coordinates, message);

  @override
  String toString() {
    if (coordinates case final coords?) {
      return 'LocationData($state: ${coords.latitude}, ${coords.longitude}'
          '${message != null ? ', $message' : ''})';
    }
    return 'LocationData($state${message != null ? ', $message' : ''})';
  }
}
