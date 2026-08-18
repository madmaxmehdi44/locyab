/// Transmission interval configuration.
///
/// Must be at least [minIntervalSeconds] and at most [maxIntervalSeconds].
class TransmissionInterval {
  static const int minIntervalSeconds = 5;
  static const int maxIntervalSeconds = 86400;

  const TransmissionInterval({
    required this.seconds,
  })  : assert(seconds >= minIntervalSeconds &&
            seconds <= maxIntervalSeconds,
            'Interval must be between $minIntervalSeconds and '
            '$maxIntervalSeconds seconds, got $seconds');

  final int seconds;

  static TransmissionInterval? tryCreate(int seconds) {
    if (seconds < minIntervalSeconds || seconds > maxIntervalSeconds) {
      return null;
    }
    return TransmissionInterval(seconds: seconds);
  }

  static const TransmissionInterval defaultInterval =
      TransmissionInterval(seconds: 60);

  static TransmissionInterval fromMinutes(int minutes) {
    return TransmissionInterval(seconds: minutes * 60);
  }

  int get minutes => seconds ~/ 60;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! TransmissionInterval) return false;
    return seconds == other.seconds;
  }

  @override
  int get hashCode => seconds.hashCode;

  @override
  String toString() => '$seconds seconds ($minutes min)';
}
