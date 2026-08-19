import 'dart:async';
import 'package:flutter/services.dart';
import '../domain/incoming_sms.dart';
import 'sms_service.dart';

/// Platform-specific SMS service using Flutter↔Kotlin MethodChannel/EventChannel.
///
/// This is the concrete [SmsService] implementation that communicates with
/// the Android native SMS layer through platform channels.
///
/// All Android types are confined here — the domain layer sees only
/// application-level types ([SmsSendResult], [SmsServiceException], etc.).
///
/// Testing uses [FakeSmsPlatformAdapter] which does not require Android.
class AndroidSmsService implements SmsService {
  final SmsPlatformAdapter _platformAdapter;

  Stream<IncomingSms>? _receiveStream;

  /// Creates with the given platform adapter.
  ///
  /// In production, pass a [KotlinSmsPlatformAdapter] that communicates
  /// with the Kotlin side. In tests, use [FakeSmsPlatformAdapter].
  AndroidSmsService(this._platformAdapter);

  @override
  Future<SmsSendResult> sendSms(String phoneNumber, String message) async {
    // Validate phone number
    if (phoneNumber.isEmpty || !_isPhoneNumberValid(phoneNumber)) {
      return SmsSendResult.invalidNumber;
    }

    // Validate message
    if (message.isEmpty) {
      return SmsSendResult.invalidNumber;
    }

    // Check if sending is possible first
    final canSendResult = await canSend();
    if (!canSendResult) {
      // Determine the specific reason
      final permissionState = await _platformAdapter.getSendPermissionState();
      if (permissionState == SmsPermissionState.denied ||
          permissionState == SmsPermissionState.permanentlyDenied) {
        return SmsSendResult.permissionDenied;
      }

      final simAvailable = await _platformAdapter.isSimAvailable();
      if (!simAvailable) {
        return SmsSendResult.noSim;
      }

      // Could be network error or other
      return SmsSendResult.unknown;
    }

    try {
      final result = await _platformAdapter.sendSms(phoneNumber, message);
      return result;
    } on PlatformException catch (e) {
      // Map platform exceptions to send results
      return _mapSendError(e);
    } catch (e) {
      return SmsSendResult.unknown;
    }
  }

  @override
  Future<bool> canSend() async {
    final permissionState = await _platformAdapter.getSendPermissionState();
    if (permissionState == SmsPermissionState.denied ||
        permissionState == SmsPermissionState.permanentlyDenied) {
      return false;
    }

    final simAvailable = await _platformAdapter.isSimAvailable();
    if (!simAvailable) {
      return false;
    }

    return true;
  }

  @override
  Future<String?> getDefaultPhoneNumber() async {
    return await _platformAdapter.getDefaultPhoneNumber();
  }

  /// Returns a stream of incoming SMS messages.
  ///
  /// Callers should listen to this stream to receive SMS events.
  /// The stream emits [IncomingSms] objects for each received message.
  Stream<IncomingSms> getIncomingSmsStream() {
    _receiveStream ??= _platformAdapter.receiveSmsStream();
    return _receiveStream!;
  }

  /// Checks if a phone number is valid (non-empty, has at least some digits).
  bool _isPhoneNumberValid(String phoneNumber) {
    if (phoneNumber.isEmpty) return false;
    // Check if there's at least some digit content
    final digitCount = phoneNumber.replaceAll(RegExp(r'\D'), '').length;
    return digitCount >= 3; // At least 3 digits to be considered a phone number
  }

  SmsSendResult _mapSendError(PlatformException e) {
    switch (e.code) {
      case 'SMS_PERMISSION_DENIED':
        return SmsSendResult.permissionDenied;
      case 'NO_SIM':
        return SmsSendResult.noSim;
      case 'NETWORK_ERROR':
        return SmsSendResult.networkError;
      case 'INVALID_NUMBER':
        return SmsSendResult.invalidNumber;
      default:
        return SmsSendResult.unknown;
    }
  }
}

/// Platform adapter interface for SMS operations.
///
/// This abstraction allows the [AndroidSmsService] to work with either
/// a real Kotlin adapter or a fake for testing.
abstract class SmsPlatformAdapter {
  /// Sends an SMS to the given phone number with the given message.
  /// Returns the send result.
  Future<SmsSendResult> sendSms(String phoneNumber, String message);

  /// Returns the current state of the SEND_SMS permission.
  Future<SmsPermissionState> getSendPermissionState();

  /// Returns whether a SIM is available.
  Future<bool> isSimAvailable();

  /// Returns the default phone number of the device, if available.
  Future<String?> getDefaultPhoneNumber();

  /// Returns a stream of incoming SMS messages.
  Stream<IncomingSms> receiveSmsStream();

  /// Requests the SEND_SMS permission.
  /// Returns the resulting permission state.
  Future<SmsPermissionState> requestSendPermission();
}

/// Fake platform adapter for testing.
///
/// Does not require Android. All behavior is configurable.
class FakeSmsPlatformAdapter implements SmsPlatformAdapter {
  /// The permission state to return from [getSendPermissionState].
  SmsPermissionState permissionState = SmsPermissionState.notDetermined;

  /// Whether to simulate a SIM being available.
  bool simAvailable = true;

  /// The default phone number to return.
  String? defaultPhoneNumber;

  /// If set, [sendSms] will throw this exception instead of sending.
  PlatformException? sendException;

  /// If set, [sendSms] will return this result instead of sending.
  SmsSendResult? sendResultOverride;

  /// Controller for the receive stream. Use [addReceivedSms] to push events.
  final _receiveController = StreamController<IncomingSms>.broadcast();
  bool _receiveClosed = false;

  @override
  Future<SmsSendResult> sendSms(String phoneNumber, String message) async {
    if (sendException != null) throw sendException!;
    if (sendResultOverride != null) return sendResultOverride!;
    return SmsSendResult.sent;
  }

  @override
  Future<SmsPermissionState> getSendPermissionState() async => permissionState;

  @override
  Future<bool> isSimAvailable() async => simAvailable;

  @override
  Future<String?> getDefaultPhoneNumber() async => defaultPhoneNumber;

  @override
  Stream<IncomingSms> receiveSmsStream() {
    if (_receiveClosed) {
      return Stream.empty();
    }
    return _receiveController.stream;
  }

  /// Adds an SMS to the receive stream.
  void addReceivedSms(IncomingSms sms) {
    if (!_receiveClosed) {
      _receiveController.add(sms);
    }
  }

  /// Closes the receive stream.
  void closeReceiveStream() {
    _receiveClosed = true;
    _receiveController.close();
  }

  @override
  Future<SmsPermissionState> requestSendPermission() async => permissionState;
}
