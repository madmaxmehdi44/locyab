import 'package:flutter/services.dart';
import 'package:locyab/domain/sms_event.dart';
import 'package:locyab/services/android_sms_service.dart';
import 'package:locyab/services/sms_service.dart';

/// Real Dart-side SMS platform adapter that bridges to the Kotlin SmsPlugin
/// via Flutter MethodChannel and EventChannel.
///
/// This is the production adapter. Tests continue to use
/// [FakeSmsPlatformAdapter].
class KotlinSmsPlatformAdapter implements SmsPlatformAdapter {
  static const MethodChannel _methodChannel = MethodChannel(
    'com.example.locyab/sms',
  );
  static const EventChannel _eventChannel = EventChannel(
    'com.example.locyab/sms/events',
  );

  @override
  Future<SmsSendResult> sendSms(String phoneNumber, String message) async {
    try {
      final result = await _methodChannel.invokeMethod<String>('sendSms', {
        'phoneNumber': phoneNumber,
        'message': message,
      });
      return _mapSendResult(result ?? 'unknown');
    } on PlatformException catch (e) {
      return _mapPlatformException(e);
    }
  }

  @override
  Future<SmsPermissionState> getSendPermissionState() async {
    try {
      final result = await _methodChannel.invokeMethod<String>(
        'getSendPermissionState',
      );
      return _mapPermissionState(result ?? 'notDetermined');
    } on PlatformException {
      return SmsPermissionState.denied;
    }
  }

  @override
  Future<bool> isSimAvailable() async {
    try {
      final result = await _methodChannel.invokeMethod<bool>('isSimAvailable');
      return result ?? false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<String?> getDefaultPhoneNumber() async {
    try {
      final result = await _methodChannel.invokeMethod<String>(
        'getDefaultPhoneNumber',
      );
      return result;
    } on PlatformException {
      return null;
    }
  }

  @override
  Stream<IncomingSms> receiveSmsStream() {
    return _eventChannel
        .receiveBroadcastStream()
        .map(_parseSmsEvent)
        .handleError((error) {
          // Silently ignore stream errors — SMS reception failures
          // should not crash the app.
        });
  }

  @override
  Future<SmsPermissionState> requestSendPermission() async {
    try {
      await _methodChannel.invokeMethod('requestSendPermission');
      // Re-query after the (possibly async) native permission flow settles.
      return await getSendPermissionState();
    } on PlatformException {
      return SmsPermissionState.denied;
    }
  }

  static IncomingSms _parseSmsEvent(dynamic event) {
    if (event is! Map<Object?, Object?>) {
      return IncomingSms(sender: 'unknown', body: '');
    }
    final map = event.cast<String, dynamic>();
    final sender = map['sender'] as String? ?? '';
    final body = map['message'] as String? ?? '';
    final timestamp =
        map['timestamp'] as int? ?? map['timestampMillis'] as int?;
    return IncomingSms(sender: sender, body: body, timestampMillis: timestamp);
  }

  static SmsSendResult _mapSendResult(String result) {
    return switch (result) {
      'sent' => SmsSendResult.sent,
      'sentUnconfirmed' => SmsSendResult.sentUnconfirmed,
      'permissionDenied' => SmsSendResult.permissionDenied,
      'noSim' => SmsSendResult.noSim,
      'networkError' => SmsSendResult.networkError,
      'invalidNumber' => SmsSendResult.invalidNumber,
      _ => SmsSendResult.unknown,
    };
  }

  static SmsPermissionState _mapPermissionState(String state) {
    return switch (state) {
      'granted' => SmsPermissionState.granted,
      'denied' => SmsPermissionState.denied,
      'permanentlyDenied' => SmsPermissionState.permanentlyDenied,
      _ => SmsPermissionState.notDetermined,
    };
  }

  static SmsSendResult _mapPlatformException(PlatformException e) {
    return switch (e.code) {
      'SMS_PERMISSION_DENIED' => SmsSendResult.permissionDenied,
      'NO_SIM' => SmsSendResult.noSim,
      'NETWORK_ERROR' => SmsSendResult.networkError,
      'INVALID_NUMBER' => SmsSendResult.invalidNumber,
      _ => SmsSendResult.unknown,
    };
  }
}
