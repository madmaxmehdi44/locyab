/// Application operating mode.
///
/// Locyab operates in one of two modes:
/// - [AppMode.client]: The device sends its location via SMS to a Server.
/// - [AppMode.server]: The device receives location SMS messages from Clients
///   and displays them on a map.
enum AppMode {
  /// Client mode: send location via SMS.
  client,

  /// Server mode: receive location via SMS and display on map.
  server,
}

extension AppModeExtension on AppMode {
  /// Human-readable display name for the mode.
  String get displayName {
    switch (this) {
      case AppMode.client:
        return 'Client';
      case AppMode.server:
        return 'Server';
    }
  }

  /// Short description of what this mode does.
  String get description {
    switch (this) {
      case AppMode.client:
        return 'Send your location to a Server via SMS';
      case AppMode.server:
        return 'Receive locations from Clients via SMS';
    }
  }
}
