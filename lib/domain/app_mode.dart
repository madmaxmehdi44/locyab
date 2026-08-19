/// Application operating mode.
///
/// Locyab has two modes:
/// - [client]: Sends location via SMS to a Server.
/// - [server]: Receives location via SMS from Clients.
enum AppMode {
  /// Client mode — send location to Server via SMS.
  client,

  /// Server mode — receive location from Clients via SMS.
  server,
}

extension AppModeExtension on AppMode {
  String get displayName {
    switch (this) {
      case AppMode.client:
        return 'Client';
      case AppMode.server:
        return 'Server';
    }
  }

  String get description {
    switch (this) {
      case AppMode.client:
        return 'Send your location to a Server phone via SMS';
      case AppMode.server:
        return 'Receive locations from Clients via SMS';
    }
  }
}
