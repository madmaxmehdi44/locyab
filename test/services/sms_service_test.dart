import 'package:flutter_test/flutter_test.dart';
import 'package:locyab/services/sms_service.dart';

void main() {
  group('SmsService (interface)', () {
    test('abstract class exists', () {
      expect(SmsService, isA<Type>());
    });
  });

  group('SmsSendResult', () {
    test('has all expected results', () {
      expect(SmsSendResult.values, hasLength(7));
      expect(SmsSendResult.values, contains(SmsSendResult.sent));
      expect(SmsSendResult.values, contains(SmsSendResult.sentUnconfirmed));
      expect(SmsSendResult.values, contains(SmsSendResult.permissionDenied));
      expect(SmsSendResult.values, contains(SmsSendResult.noSim));
      expect(SmsSendResult.values, contains(SmsSendResult.networkError));
      expect(SmsSendResult.values, contains(SmsSendResult.invalidNumber));
      expect(SmsSendResult.values, contains(SmsSendResult.unknown));
    });

    test('sent indicates success', () {
      expect(SmsSendResult.sent.name, equals('sent'));
    });

    test('permissionDenied indicates auth failure', () {
      expect(SmsSendResult.permissionDenied.name, equals('permissionDenied'));
    });
  });

  group('SmsServiceException', () {
    test('creates with message', () {
      const exception = SmsServiceException('Send failed');
      expect(exception.message, equals('Send failed'));
      expect(exception.type, equals(SmsServiceErrorType.unknown));
    });

    test('creates with specific type', () {
      const exception = SmsServiceException(
        'No SIM',
        type: SmsServiceErrorType.noSim,
      );
      expect(exception.type, equals(SmsServiceErrorType.noSim));
    });
  });

  group('SmsServiceErrorType', () {
    test('has all error types', () {
      expect(SmsServiceErrorType.values, hasLength(5));
      expect(SmsServiceErrorType.values, contains(SmsServiceErrorType.unknown));
      expect(
        SmsServiceErrorType.values,
        contains(SmsServiceErrorType.permissionDenied),
      );
      expect(SmsServiceErrorType.values, contains(SmsServiceErrorType.noSim));
      expect(
        SmsServiceErrorType.values,
        contains(SmsServiceErrorType.networkError),
      );
      expect(
        SmsServiceErrorType.values,
        contains(SmsServiceErrorType.invalidNumber),
      );
    });
  });
}
