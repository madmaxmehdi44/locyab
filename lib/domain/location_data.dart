import 'package:flutter/foundation.dart';
import 'lat_lng.dart';

/// The state of a location in the application.
///
/// Distinguishes between:
/// - No location available
/// - Location available (valid)
/// - Location is stale
/// - Location update in progress
/// - Location update failed
enum LocationState {
  /// No location has been acquired or received.
  none('No location'),

  /// A valid location is available.
  available('Location available'),

  /// The location is known but may be outdated.
  stale('Location may be outdated'),

  /// A location update is currently in progress.
  updating('Updating location'),

  /// The most recent location update attempt failed.
  failed('Location update failed');

  final String displayName;
  const LocationState(this.displayName);
}

/// Represents the current location state with optional coordinates and metadata.
/// This is application state, not merely a temporary UI value.
@immutable
class LocationData {
  const LocationData({
    required this.state,
    this.coordinates,
    this.message,
    this.timestamp,
  });

  /// The current location state.
  final LocationState state;

  /// The coordinates if available, otherwise `null`.
  final LatLng? coordinates;

  /// An optional human-readable message describing the state.
  final String? message;

  /// The time of the last state change or coordinate update.
  final DateTime? timestamp;

  /// Creates a [LocationData] representing no location.
  static const LocationData none = LocationData(
    state: LocationState.none,
    coordinates: null,
    message: 'No location available',
    timestamp: null,
  );

  /// Creates a [LocationData] representing a valid location.
  static LocationData available(
    LatLng coordinates, {
    String? message,
    DateTime? timestamp,
  }) {
    return LocationData(
      state: LocationState.available,
      coordinates: coordinates,
      message: message ?? 'Location available',
      timestamp: timestamp ?? DateTime.now(),
    );
  }

  /// Creates a [LocationData] representing a stale location.
  static LocationData stale(LatLng coordinates, {String? message}) {
    return LocationData(
      state: LocationState.stale,
      coordinates: coordinates,
      message: message ?? 'Location may be outdated',
      timestamp: DateTime.now(),
    );
  }

  /// Creates a [LocationData] representing an in-progress update.
  static LocationData updating({String? message}) {
    return LocationData(
      state: LocationState.updating,
      coordinates: null,
      message: message ?? 'Acquiring location...',
      timestamp: null,
    );
  }

  /// Creates a [LocationData] representing a failed update.
  static LocationData failed({String? message}) {
    return LocationData(
      state: LocationState.failed,
      coordinates: null,
      message: message ?? 'Location update failed',
      timestamp: null,
    );
  }

  /// Returns `true` if the location is valid and usable.
  bool get isValid => state == LocationState.available;

  /// Returns `true` if coordinates are available (valid or stale).
  bool get hasCoordinates =>
      state == LocationState.available || state == LocationState.stale;

  /// Returns `true` if the location state is terminal (available, stale, or failed).
  bool get isTerminal =>
      state == LocationState.available ||
      state == LocationState.stale ||
      state == LocationState.failed;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! LocationData) return false;
    return state == other.state &&
        coordinates == other.coordinates &&
        message == other.message &&
        timestamp == other.timestamp;
  }

  @override
  int get hashCode => Object.hash(state, coordinates, message, timestamp);

  @override
  String toString() {
    final parts = <String>['state: ${state.displayName}'];
    if (coordinates != null) {
      parts.add('coords: $coordinates');
    }
    if (message != null) {
      parts.add('message: $message');
    }
    if (timestamp != null) {
      parts.add('timestamp: $timestamp');
    }
    return 'LocationData(${parts.join(', ')})';
  }
}
