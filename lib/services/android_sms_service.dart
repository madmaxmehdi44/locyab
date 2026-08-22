import 'dart:async';
import 'package:flutter/services.dart';
import '../domain/sms_event.dart';
import 'sms_service.dart';
import 'sms_diagnostics_gate.dart';

/// Platform-specific SMS service using Flutter↔Kotlin MethodChannel/EventChannel.
class AndroidSmsService implements SmsService {
  final SmsPlatformAdapter _platformAdapter;
  Stream<IncomingSms>? _receiveStream;

  AndroidSmsService(this._platformAdapter);

  @override
  Future<SmsSendResult> sendSms(String phoneNumber, String message) async {
    // DIAGNOSTIC SMS SAFETY GATE — must be checked before any real SMS send.
    if (!realSmsTransmissionAllowed) {
      return SmsSendResult.unknown;
    }

    if (phoneNumber.isEmpty || !_isPhoneNumberValid(phoneNumber)) {
      return SmsSendResult.invalidNumber;
    }
    if (message.isEmpty) {
      return SmsSendResult.invalidNumber;
    }
    final canSendResult = await canSend();
    if (!canSendResult) {
      final permissionState = await _platformAdapter.getSendPermissionState();
      if (permissionState == SmsPermissionState.denied ||
          permissionState == SmsPermissionState.permanentlyDenied) {
        return SmsSendResult.permissionDenied;
      }
      final simAvailable = await _platformAdapter.isSimAvailable();
      if (!simAvailable) {
        return SmsSendResult.noSim;
      }
      return SmsSendResult.unknown;
    }
    try {
      final result = await _platformAdapter.sendSms(phoneNumber, message);
      return result;
    } on PlatformException catch (e) {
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

  @override
  Future<SmsPermissionState> getSendPermissionState() async {
    return await _platformAdapter.getSendPermissionState();
  }

  @override
  Future<SmsPermissionState> requestSendPermission() async {
    return await _platformAdapter.requestSendPermission();
  }

  @override
  Stream<IncomingSms> getIncomingSmsStream() {
    _receiveStream ??= _platformAdapter.receiveSmsStream();
    return _receiveStream!;
  }

  bool _isPhoneNumberValid(String phoneNumber) {
    if (phoneNumber.isEmpty) return false;
    final digitCount = phoneNumber.replaceAll(RegExp(r'\D'), '').length;
    return digitCount >= 3;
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
abstract class SmsPlatformAdapter {
  Future<SmsSendResult> sendSms(String phoneNumber, String message);
  Future<SmsPermissionState> getSendPermissionState();
  Future<bool> isSimAvailable();
  Future<String?> getDefaultPhoneNumber();
  Stream<IncomingSms> receiveSmsStream();
  Future<SmsPermissionState> requestSendPermission();
}

/// Fake platform adapter for testing.
class FakeSmsPlatformAdapter implements SmsPlatformAdapter {
  SmsPermissionState permissionState = SmsPermissionState.notDetermined;
  bool simAvailable = true;
  String? defaultPhoneNumber;
  PlatformException? sendException;
  SmsSendResult? sendResultOverride;
  final _receiveController = StreamController<IncomingSms>.broadcast();
  bool _receiveClosed = false;
  int _sendCount = 0;

  @override
  Future<SmsSendResult> sendSms(String phoneNumber, String message) async {
    _sendCount++;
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

  void addReceivedSms(IncomingSms sms) {
    if (!_receiveClosed) {
      _receiveController.add(sms);
    }
  }

  void closeReceiveStream() {
    _receiveClosed = true;
    _receiveController.close();
  }

  @override
  Future<SmsPermissionState> requestSendPermission() async => permissionState;

  int get sendCount => _sendCount;
}
