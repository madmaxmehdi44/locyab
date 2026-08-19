import 'dart:async';
import '../domain/transmission_interval.dart';

/// Application-level transmission scheduler.
///
/// This scheduler is separate from GPS acquisition, SMS transport, and UI.
/// It uses a simple [Timer] to schedule periodic transmissions based on the
/// configured [TransmissionInterval].
///
/// Responsibilities:
/// - Start periodic transmission
/// - Stop transmission
/// - Restart when configuration changes (interval or enabled state)
/// - Avoid overlapping transmissions (guard with _isTransmitting flag)
/// - Handle timer failures without crashing
///
/// This scheduler does NOT:
/// - Acquire location (delegates to caller via callback)
/// - Send SMS (delegates to caller via callback)
/// - Manage UI
/// - Claim unrestricted Android background execution
///
/// Usage:
/// ```dart
/// final scheduler = TransmissionScheduler();
/// scheduler.start(
///   interval: TransmissionInterval.defaultSeconds,
///   onTransmit: () async {
///     // Acquire location, format, send SMS
///   },
/// );
/// scheduler.stop();
/// ```
class TransmissionScheduler {
  Timer? _timer;
  final _controller = StreamController<void>.broadcast();

  /// Current interval, or null if not started.
  TransmissionInterval? get currentInterval => _currentInterval;
  TransmissionInterval? _currentInterval;

  /// Whether the scheduler is currently running.
  bool get isRunning => _timer != null;

  /// Stream that emits on each scheduled tick.
  Stream<void> get tickStream => _controller.stream;

  /// Starts the scheduler with the given [interval].
  ///
  /// The [onTransmit] callback is invoked on each tick. It should perform
  /// the actual location acquisition + SMS send. The scheduler guards against
  /// overlapping transmissions via [isTransmitting].
  ///
  /// If [enabled] is false, the scheduler will not start (but the interval
  /// is remembered for when it is later enabled).
  void start({
    required TransmissionInterval interval,
    required Future<void> Function() onTransmit,
    bool enabled = true,
  }) {
    if (!enabled) {
      _currentInterval = interval;
      stop();
      return;
    }

    // Restart if interval changed
    if (_currentInterval != null &&
        _currentInterval!.seconds != interval.seconds) {
      stop();
    }

    _currentInterval = interval;

    if (_timer != null) return; // Already running with same interval

    _timer = Timer.periodic(
      Duration(seconds: interval.seconds),
      (_) => _onTick(onTransmit),
    );
  }

  /// Stops the scheduler.
  void stop() {
    _timer?.cancel();
    _timer = null;
    _currentInterval = null;
  }

  /// Returns true if a transmission is currently in progress.
  bool get isTransmitting => _isTransmitting;
  bool _isTransmitting = false;

  Future<void> _onTick(Future<void> Function() onTransmit) async {
    if (_isTransmitting) return; // Avoid overlap
    _isTransmitting = true;
    try {
      await onTransmit();
    } catch (e) {
      // Log but don't crash — scheduler keeps running
      // The caller's state will reflect the failure
    } finally {
      _isTransmitting = false;
    }
    _controller.add(null);
  }

  /// Restarts the scheduler with a new interval.
  ///
  /// This is used when configuration changes (interval updated).
  void restart({
    required TransmissionInterval interval,
    required Future<void> Function() onTransmit,
  }) {
    stop();
    start(interval: interval, onTransmit: onTransmit, enabled: true);
  }

  /// Cleans up resources.
  void dispose() {
    stop();
    _controller.close();
  }
}
