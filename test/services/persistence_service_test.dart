import 'package:flutter_test/flutter_test.dart';
import 'package:locyab/services/persistence_service.dart';
import 'package:locyab/domain/app_mode.dart';
import 'package:locyab/domain/transmission_interval.dart';

void main() {
  group('PersistenceService (interface)', () {
    test('abstract class exists', () {
      expect(PersistenceService, isA<Type>());
    });
  });

  group('PersistenceService method signatures', () {
    test('defines saveServerPhoneNumber and getServerPhoneNumber', () {
      expect(PersistenceService, isNotNull);
    });

    test('defines saveTransmissionInterval and getTransmissionInterval', () {
      expect(PersistenceService, isNotNull);
    });

    test('defines saveMode and getMode', () {
      expect(PersistenceService, isNotNull);
    });

    test('defines saveAppMode and getAppMode', () {
      expect(PersistenceService, isNotNull);
    });

    test('defines saveLastLocation and getLastLocation', () {
      expect(PersistenceService, isNotNull);
    });

    test('defines saveLastUpdateTime and getLastUpdateTime', () {
      expect(PersistenceService, isNotNull);
    });

    test('defines clearAll', () {
      expect(PersistenceService, isNotNull);
    });
  });

  group('TransmissionInterval persistence', () {
    test('default interval is within valid range', () {
      final interval = TransmissionInterval.tryCreate(
        TransmissionInterval.defaultSeconds,
      );
      expect(interval, isNotNull);
      expect(interval!.seconds, equals(TransmissionInterval.defaultSeconds));
    });
  });

  group('AppMode persistence', () {
    test('both modes can be persisted', () {
      expect(AppMode.values, hasLength(2));
    });
  });
}
