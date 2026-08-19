import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:locyab/domain/incoming_sms.dart';
import 'package:locyab/domain/lat_lng.dart';
import 'package:locyab/domain/message_formatter.dart';
import 'package:locyab/services/android_sms_service.dart';
import 'package:locyab/services/sms_service.dart';

void main() {
  group('SMS payload generation', () {
    test('valid coordinate produces LAT,LNG payload', () {
      const location = LatLng(latitude: 35.721903, longitude: 51.334812);
      final payload = formatLocationForSms(location);
      expect(payload, '35.721903,51.334812');
    });

    test('negative coordinates produce valid payload', () {
      const location = LatLng(latitude: -33.8688, longitude: 151.2093);
      final payload = formatLocationForSms(location);
      expect(payload, '-33.8688,151.2093');
    });

    test('boundary coordinates produce valid payload', () {
      const location = LatLng(latitude: 90.0, longitude: -180.0);
      final payload = formatLocationForSms(location);
      expect(payload, '90.0,-180.0');
    });

    test('latitude 0 produces valid payload', () {
      const location = LatLng(latitude: 0.0, longitude: 0.0);
      final payload = formatLocationForSms(location);
      expect(payload, '0.0,0.0');
    });

    test('longitude 180 produces valid payload', () {
      const location = LatLng(latitude: 45.0, longitude: 180.0);
      final payload = formatLocationForSms(location);
      expect(payload, '45.0,180.0');
    });
  });

  group('IncomingSms', () {
    test('creates with required fields', () {
      const sms = IncomingSms(
        sender: '+123****7890',
        body: '35.721903,51.334812',
      );
      expect(sms.sender, '+123****7890');
      expect(sms.body, '35.721903,51.334812');
      expect(sms.timestampMillis, isNull);
    });

    test('creates with timestamp', () {
      const sms = IncomingSms(
        sender: '+123****7890',
        body: '35.721903,51.334812',
        timestampMillis: 1690000000000,
      );
      expect(sms.timestampMillis, 1690000000000);
    });

    test('equality works', () {
      const sms1 = IncomingSms(
        sender: '+1',
        body: 'body',
        timestampMillis: 100,
      );
      const sms2 = IncomingSms(
        sender: '+1',
        body: 'body',
        timestampMillis: 100,
      );
      expect(sms1, equals(sms2));
    });

    test('equality distinguishes different senders', () {
      const sms1 = IncomingSms(sender: '+1', body: 'body');
      const sms2 = IncomingSms(sender: '+2', body: 'body');
      expect(sms1, isNot(equals(sms2)));
    });
  });

  group('SmsSendResult', () {
    test('has all expected values', () {
      expect(SmsSendResult.values, contains(SmsSendResult.sent));
      expect(SmsSendResult.values, contains(SmsSendResult.sentUnconfirmed));
      expect(SmsSendResult.values, contains(SmsSendResult.permissionDenied));
      expect(SmsSendResult.values, contains(SmsSendResult.noSim));
      expect(SmsSendResult.values, contains(SmsSendResult.networkError));
      expect(SmsSendResult.values, contains(SmsSendResult.invalidNumber));
      expect(SmsSendResult.values, contains(SmsSendResult.unknown));
      expect(SmsSendResult.values.length, 7);
    });
  });

  group('SmsPermissionState', () {
    test('has all expected values', () {
      expect(
        SmsPermissionState.values,
        contains(SmsPermissionState.notDetermined),
      );
      expect(SmsPermissionState.values, contains(SmsPermissionState.granted));
      expect(SmsPermissionState.values, contains(SmsPermissionState.denied));
      expect(
        SmsPermissionState.values,
        contains(SmsPermissionState.permanentlyDenied),
      );
      expect(SmsPermissionState.values.length, 4);
    });
  });

  group('SmsMultipartAssembler', () {
    test('single segment assembles immediately', () {
      final assembler = SmsMultipartAssembler();
      final segment = SmsSegmentData(
        referenceNumber: 1,
        sequenceIndex: 0,
        totalSegments: 1,
        sender: '+123****7890',
        body: '35.721903,51.334812',
      );

      final state = assembler.addSegment(segment);
      expect(state, SmsAssemblyState.complete);

      final msg = assembler.getCompletedMessage(1);
      expect(msg, isNotNull);
      if (msg != null) {
        expect(msg.body, '35.721903,51.334812');
        expect(msg.sender, '+123****7890');
      }
    });

    test('two segments assemble into complete message', () {
      final assembler = SmsMultipartAssembler();

      final seg1 = SmsSegmentData(
        referenceNumber: 1,
        sequenceIndex: 0,
        totalSegments: 2,
        sender: '+123****7890',
        body: '35.7',
      );
      final seg2 = SmsSegmentData(
        referenceNumber: 1,
        sequenceIndex: 1,
        totalSegments: 2,
        sender: '+123****7890',
        body: '21903,51.334812',
      );

      var state = assembler.addSegment(seg1);
      expect(state, SmsAssemblyState.incomplete);

      state = assembler.addSegment(seg2);
      expect(state, SmsAssemblyState.complete);

      final msg = assembler.getCompletedMessage(1);
      expect(msg, isNotNull);
      expect(msg!.body, '35.721903,51.334812');
    });

    test('out-of-order segments assemble when complete', () {
      final assembler = SmsMultipartAssembler();

      final seg1 = SmsSegmentData(
        referenceNumber: 1,
        sequenceIndex: 1,
        totalSegments: 3,
        sender: '+123****7890',
        body: '721903,51.3',
      );
      final seg2 = SmsSegmentData(
        referenceNumber: 1,
        sequenceIndex: 0,
        totalSegments: 3,
        sender: '+123****7890',
        body: '35.',
      );
      final seg3 = SmsSegmentData(
        referenceNumber: 1,
        sequenceIndex: 2,
        totalSegments: 3,
        sender: '+123****7890',
        body: '34812',
      );

      assembler.addSegment(seg1);
      assembler.addSegment(seg2);
      var state = assembler.addSegment(seg3);
      expect(state, SmsAssemblyState.complete);

      final msg = assembler.getCompletedMessage(1);
      expect(msg, isNotNull);
      expect(msg!.body, '35.721903,51.334812');
    });

    test('duplicate segment is ignored', () {
      final assembler = SmsMultipartAssembler();

      final seg1 = SmsSegmentData(
        referenceNumber: 1,
        sequenceIndex: 0,
        totalSegments: 1,
        sender: '+123****7890',
        body: 'test',
      );

      assembler.addSegment(seg1);
      assembler.addSegment(seg1);
      expect(assembler.totalSegmentsReceived, 1);
    });

    test('incomplete message returns null from getCompletedMessage', () {
      final assembler = SmsMultipartAssembler();

      final seg1 = SmsSegmentData(
        referenceNumber: 1,
        sequenceIndex: 0,
        totalSegments: 3,
        sender: '+123****7890',
        body: 'part1',
      );

      assembler.addSegment(seg1);
      expect(assembler.getCompletedMessage(1), isNull);
    });

    test('getCompletedMessages returns all complete messages', () {
      final assembler = SmsMultipartAssembler();

      assembler.addSegment(
        SmsSegmentData(
          referenceNumber: 1,
          sequenceIndex: 0,
          totalSegments: 1,
          sender: '+111',
          body: 'msg1',
        ),
      );

      assembler.addSegment(
        SmsSegmentData(
          referenceNumber: 2,
          sequenceIndex: 0,
          totalSegments: 2,
          sender: '+222',
          body: 'msg2a',
        ),
      );
      assembler.addSegment(
        SmsSegmentData(
          referenceNumber: 2,
          sequenceIndex: 1,
          totalSegments: 2,
          sender: '+222',
          body: 'msg2b',
        ),
      );

      final completed = assembler.getCompletedMessages();
      expect(completed.length, 2);
      expect(completed[0].body, 'msg1');
      expect(completed[1].body, 'msg2amsg2b');
    });

    test('getCompletedMessage cleans up after retrieval', () {
      final assembler = SmsMultipartAssembler();
      assembler.addSegment(
        SmsSegmentData(
          referenceNumber: 1,
          sequenceIndex: 0,
          totalSegments: 1,
          sender: '+123',
          body: 'test',
        ),
      );
      assembler.getCompletedMessage(1);
      expect(assembler.getCompletedMessage(1), isNull);
      expect(assembler.totalSegmentsReceived, 0);
    });
  });

  group('SmsSegmentData', () {
    test('isLast is true for last segment', () {
      final seg = SmsSegmentData(
        referenceNumber: 1,
        sequenceIndex: 2,
        totalSegments: 3,
        sender: '+123',
        body: 'test',
      );
      expect(seg.isLast, isTrue);
    });

    test('isLast is false for non-last segment', () {
      final seg = SmsSegmentData(
        referenceNumber: 1,
        sequenceIndex: 0,
        totalSegments: 3,
        sender: '+123',
        body: 'test',
      );
      expect(seg.isLast, isFalse);
    });

    test('isLast is true for single segment', () {
      final seg = SmsSegmentData(
        referenceNumber: 1,
        sequenceIndex: 0,
        totalSegments: 1,
        sender: '+123',
        body: 'test',
      );
      expect(seg.isLast, isTrue);
    });
  });

  group('FakeSmsPlatformAdapter', () {
    test('sendSms returns sent by default', () async {
      final adapter = FakeSmsPlatformAdapter();
      final result = await adapter.sendSms('+123****7890', 'test');
      expect(result, SmsSendResult.sent);
    });

    test('sendSms returns override result', () async {
      final adapter = FakeSmsPlatformAdapter();
      adapter.sendResultOverride = SmsSendResult.permissionDenied;
      final result = await adapter.sendSms('+123****7890', 'test');
      expect(result, SmsSendResult.permissionDenied);
    });

    test('sendSms throws exception when configured', () async {
      final adapter = FakeSmsPlatformAdapter();
      adapter.sendException = PlatformException(
        code: 'SMS_PERMISSION_DENIED',
        message: 'Permission denied',
      );
      await expectLater(
        adapter.sendSms('+123****7890', 'test'),
        throwsA(isA<PlatformException>()),
      );
    });

    test('getSendPermissionState returns configured state', () async {
      final adapter = FakeSmsPlatformAdapter();
      adapter.permissionState = SmsPermissionState.granted;
      expect(
        await adapter.getSendPermissionState(),
        SmsPermissionState.granted,
      );

      adapter.permissionState = SmsPermissionState.permanentlyDenied;
      expect(
        await adapter.getSendPermissionState(),
        SmsPermissionState.permanentlyDenied,
      );
    });

    test('isSimAvailable returns configured value', () async {
      final adapter = FakeSmsPlatformAdapter();
      adapter.simAvailable = false;
      expect(await adapter.isSimAvailable(), isFalse);
    });

    test('getDefaultPhoneNumber returns configured value', () async {
      final adapter = FakeSmsPlatformAdapter();
      adapter.defaultPhoneNumber = '+123****7890';
      expect(await adapter.getDefaultPhoneNumber(), '+123****7890');
    });

    test('receiveSmsStream delivers added SMS', () async {
      final adapter = FakeSmsPlatformAdapter();

      final received = <IncomingSms>[];
      final sub = adapter.receiveSmsStream().listen(received.add);

      adapter.addReceivedSms(const IncomingSms(sender: '+123', body: 'test'));
      await Future.delayed(const Duration(milliseconds: 50));

      expect(received.length, 1);
      expect(received.first.sender, '+123');
      sub.cancel();
    });

    test('receiveSmsStream closing prevents further events', () async {
      final adapter = FakeSmsPlatformAdapter();

      final received = <IncomingSms>[];
      final sub = adapter.receiveSmsStream().listen(received.add);

      adapter.closeReceiveStream();
      adapter.addReceivedSms(const IncomingSms(sender: '+123', body: 'test'));
      await Future.delayed(const Duration(milliseconds: 50));

      expect(received.length, 0);
      sub.cancel();
    });

    test('multiple listeners receive same events', () async {
      final adapter = FakeSmsPlatformAdapter();

      final receivedA = <IncomingSms>[];
      final receivedB = <IncomingSms>[];
      adapter.receiveSmsStream().listen(receivedA.add);
      adapter.receiveSmsStream().listen(receivedB.add);

      adapter.addReceivedSms(const IncomingSms(sender: '+123', body: 'test'));
      await Future.delayed(const Duration(milliseconds: 50));

      expect(receivedA.length, 1);
      expect(receivedB.length, 1);
    });

    test('requestSendPermission returns configured state', () async {
      final adapter = FakeSmsPlatformAdapter();
      adapter.permissionState = SmsPermissionState.denied;
      expect(await adapter.requestSendPermission(), SmsPermissionState.denied);
    });
  });

  group('AndroidSmsService', () {
    test('sendSms returns invalidNumber for empty phone', () async {
      final adapter = FakeSmsPlatformAdapter();
      final service = AndroidSmsService(adapter);
      final result = await service.sendSms('', '35.721903,51.334812');
      expect(result, SmsSendResult.invalidNumber);
    });

    test('sendSms returns invalidNumber for empty message', () async {
      final adapter = FakeSmsPlatformAdapter();
      final service = AndroidSmsService(adapter);
      final result = await service.sendSms('+123****7890', '');
      expect(result, SmsSendResult.invalidNumber);
    });

    test('sendSms returns permissionDenied when permission denied', () async {
      final adapter = FakeSmsPlatformAdapter();
      adapter.permissionState = SmsPermissionState.denied;
      final service = AndroidSmsService(adapter);
      final result = await service.sendSms(
        '+123****7890',
        '35.721903,51.334812',
      );
      expect(result, SmsSendResult.permissionDenied);
    });

    test('sendSms returns noSim when SIM unavailable', () async {
      final adapter = FakeSmsPlatformAdapter();
      adapter.permissionState = SmsPermissionState.granted;
      adapter.simAvailable = false;
      final service = AndroidSmsService(adapter);
      final result = await service.sendSms(
        '+123****7890',
        '35.721903,51.334812',
      );
      expect(result, SmsSendResult.noSim);
    });

    test('sendSms returns sent when all conditions met', () async {
      final adapter = FakeSmsPlatformAdapter();
      adapter.permissionState = SmsPermissionState.granted;
      adapter.simAvailable = true;
      final service = AndroidSmsService(adapter);
      final result = await service.sendSms(
        '+123****7890',
        '35.721903,51.334812',
      );
      expect(result, SmsSendResult.sent);
    });

    test(
      'sendSms returns sentUnconfirmed when adapter returns sentUnconfirmed',
      () async {
        final adapter = FakeSmsPlatformAdapter();
        adapter.permissionState = SmsPermissionState.granted;
        adapter.simAvailable = true;
        adapter.sendResultOverride = SmsSendResult.sentUnconfirmed;
        final service = AndroidSmsService(adapter);
        final result = await service.sendSms(
          '+123****7890',
          '35.721903,51.334812',
        );
        expect(result, SmsSendResult.sentUnconfirmed);
      },
    );

    test('canSend returns false when permission denied', () async {
      final adapter = FakeSmsPlatformAdapter();
      adapter.permissionState = SmsPermissionState.denied;
      final service = AndroidSmsService(adapter);
      expect(await service.canSend(), isFalse);
    });

    test('canSend returns false when SIM unavailable', () async {
      final adapter = FakeSmsPlatformAdapter();
      adapter.permissionState = SmsPermissionState.granted;
      adapter.simAvailable = false;
      final service = AndroidSmsService(adapter);
      expect(await service.canSend(), isFalse);
    });

    test('canSend returns true when all conditions met', () async {
      final adapter = FakeSmsPlatformAdapter();
      adapter.permissionState = SmsPermissionState.granted;
      adapter.simAvailable = true;
      final service = AndroidSmsService(adapter);
      expect(await service.canSend(), isTrue);
    });

    test('getDefaultPhoneNumber passes through adapter', () async {
      final adapter = FakeSmsPlatformAdapter();
      adapter.defaultPhoneNumber = '+123****7890';
      final service = AndroidSmsService(adapter);
      expect(await service.getDefaultPhoneNumber(), '+123****7890');
    });

    test('getDefaultPhoneNumber returns null when not set', () async {
      final adapter = FakeSmsPlatformAdapter();
      final service = AndroidSmsService(adapter);
      expect(await service.getDefaultPhoneNumber(), isNull);
    });

    test('getIncomingSmsStream delivers SMS events', () async {
      final adapter = FakeSmsPlatformAdapter();
      final service = AndroidSmsService(adapter);

      final received = <IncomingSms>[];
      final sub = service.getIncomingSmsStream().listen(received.add);

      adapter.addReceivedSms(
        const IncomingSms(sender: '+123****7890', body: '35.721903,51.334812'),
      );
      await Future.delayed(const Duration(milliseconds: 50));

      expect(received.length, 1);
      expect(received.first.body, '35.721903,51.334812');
      sub.cancel();
    });

    test('sendSms catches PlatformException and returns unknown', () async {
      final adapter = FakeSmsPlatformAdapter();
      adapter.permissionState = SmsPermissionState.granted;
      adapter.simAvailable = true;
      adapter.sendException = PlatformException(
        code: 'UNKNOWN_ERROR',
        message: 'Something went wrong',
      );
      final service = AndroidSmsService(adapter);
      final result = await service.sendSms(
        '+123****7890',
        '35.721903,51.334812',
      );
      expect(result, SmsSendResult.unknown);
    });

    test(
      'getIncomingSmsStream returns same stream on repeated calls',
      () async {
        final adapter = FakeSmsPlatformAdapter();
        final service = AndroidSmsService(adapter);

        final stream1 = service.getIncomingSmsStream();
        final stream2 = service.getIncomingSmsStream();
        expect(identical(stream1, stream2), isTrue);
      },
    );
  });
}
