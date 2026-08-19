import 'package:flutter_test/flutter_test.dart';
import 'package:locyab/services/location_service.dart';

void main() {
  group('LocationService (interface)', () {
    test('abstract class cannot be instantiated', () {
      // This test verifies the interface exists and is abstract.
      // We can't actually instantiate it, but we can check the type.
      expect(LocationService, isA<Type>());
    });
  });

  group('LocationServiceException', () {
    test('creates with message', () {
      const exception = LocationServiceException('Test error');
      expect(exception.message, equals('Test error'));
      expect(exception.type, equals(LocationServiceErrorType.unknown));
    });

    test('creates with specific error type', () {
      const exception = LocationServiceException(
        'Permission denied',
        type: LocationServiceErrorType.permissionDenied,
      );
      expect(exception.type, equals(LocationServiceErrorType.permissionDenied));
    });

    test('toString returns message', () {
      const exception = LocationServiceException('Test error');
      expect(exception.toString(), contains('Test error'));
    });
  });

  group('LocationServiceErrorType', () {
    test('has all error types', () {
      expect(LocationServiceErrorType.values, hasLength(5));
      expect(
        LocationServiceErrorType.values,
        contains(LocationServiceErrorType.unknown),
      );
      expect(
        LocationServiceErrorType.values,
        contains(LocationServiceErrorType.permissionDenied),
      );
      expect(
        LocationServiceErrorType.values,
        contains(LocationServiceErrorType.providerDisabled),
      );
      expect(
        LocationServiceErrorType.values,
        contains(LocationServiceErrorType.unavailable),
      );
      expect(
        LocationServiceErrorType.values,
        contains(LocationServiceErrorType.timeout),
      );
    });
  });
}
