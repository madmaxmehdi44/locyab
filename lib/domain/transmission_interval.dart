/// Configurable location transmission interval in seconds.
///
/// The interval must be between [minSeconds] and [maxSeconds].
///
/// The interval is represented as application configuration and is
/// separated from SMS transport, GPS acquisition, and UI.
class TransmissionInterval {
  /// Minimum allowed interval in seconds.
  static const int minSeconds = 60;

  /// Maximum allowed interval in seconds (24 hours).
  static const int maxSeconds = 86400;

  /// Default interval — 5 minutes.
  static const int defaultSeconds = 300;

  /// Creates a transmission interval.
  ///
  /// Throws [ArgumentError] if [seconds] is outside the valid range.
  const TransmissionInterval({required this.seconds})
    : assert(
        seconds >= minSeconds && seconds <= maxSeconds,
        'Transmission interval must be between $minSeconds and '
        '$maxSeconds seconds. Got $seconds.',
      );

  /// The interval in seconds.
  final int seconds;

  /// Creates an interval from minutes.
  ///
  /// Throws [ArgumentError] if [minutes] results in an invalid interval.
  factory TransmissionInterval.fromMinutes(int minutes) {
    if (minutes <= 0) {
      throw ArgumentError('Minutes must be positive, got $minutes');
    }
    final seconds = minutes * 60;
    if (seconds < minSeconds || seconds > maxSeconds) {
      throw ArgumentError(
        'Interval from $minutes minutes ($seconds seconds) is outside '
        'valid range [$minSeconds, $maxSeconds]',
      );
    }
    return TransmissionInterval(seconds: seconds);
  }

  /// Tries to create an interval from seconds.
  ///
  /// Returns `null` if [seconds] is outside the valid range.
  static TransmissionInterval? tryCreate(int seconds) {
    if (seconds < minSeconds || seconds > maxSeconds) {
      return null;
    }
    return TransmissionInterval(seconds: seconds);
  }

  /// Returns the interval in minutes (rounded down).
  int get minutes => seconds ~/ 60;

  /// Returns a human-readable description.
  String get description {
    if (seconds < 3600) {
      return '$minutes min';
    }
    final hours = seconds ~/ 3600;
    final remainingMinutes = (seconds % 3600) ~/ 60;
    if (remainingMinutes == 0) {
      return '$hours h';
    }
    return '$hours h $remainingMinutes min';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! TransmissionInterval) return false;
    return seconds == other.seconds;
  }

  @override
  int get hashCode => seconds.hashCode;

  @override
  String toString() => '$seconds seconds ($description)';
}
