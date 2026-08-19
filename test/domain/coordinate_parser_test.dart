import 'package:flutter_test/flutter_test.dart';
import 'package:locyab/domain/coordinate_parser.dart';
import 'package:locyab/domain/lat_lng.dart';
import 'package:locyab/domain/message_formatter.dart';

void main() {
  group('CoordinateParser', () {
    group('valid inputs', () {
      test('parses standard LAT,LNG', () {
        final result = CoordinateParser.parse('35.721903,51.334812');
        expect(result.isSuccess, isTrue);
        expect(result.value!.latitude, equals(35.721903));
        expect(result.value!.longitude, equals(51.334812));
      });

      test('parses integer coordinates', () {
        final result = CoordinateParser.parse('45,120');
        expect(result.isSuccess, isTrue);
        expect(result.value!.latitude, equals(45.0));
        expect(result.value!.longitude, equals(120.0));
      });

      test('parses negative coordinates', () {
        final result = CoordinateParser.parse('-35.721903,-51.334812');
        expect(result.isSuccess, isTrue);
        expect(result.value!.latitude, equals(-35.721903));
        expect(result.value!.longitude, equals(-51.334812));
      });

      test('parses with surrounding whitespace', () {
        final result = CoordinateParser.parse('  35.7  ,  51.3  ');
        expect(result.isSuccess, isTrue);
        expect(result.value!.latitude, closeTo(35.7, 0.01));
        expect(result.value!.longitude, closeTo(51.3, 0.01));
      });

      test('parses boundary latitude 90', () {
        final result = CoordinateParser.parse('90.0,0');
        expect(result.isSuccess, isTrue);
        expect(result.value!.latitude, equals(90.0));
      });

      test('parses boundary latitude -90', () {
        final result = CoordinateParser.parse('-90.0,0');
        expect(result.isSuccess, isTrue);
        expect(result.value!.latitude, equals(-90.0));
      });

      test('parses boundary longitude 180', () {
        final result = CoordinateParser.parse('0,180.0');
        expect(result.isSuccess, isTrue);
        expect(result.value!.longitude, equals(180.0));
      });

      test('parses boundary longitude -180', () {
        final result = CoordinateParser.parse('0,-180.0');
        expect(result.isSuccess, isTrue);
        expect(result.value!.longitude, equals(-180.0));
      });
    });

    group('invalid inputs - malformed', () {
      test('rejects null input', () {
        final result = CoordinateParser.parse(null);
        expect(result.isFailure, isTrue);
        expect(result.error, contains('null or empty'));
      });

      test('rejects empty string', () {
        final result = CoordinateParser.parse('');
        expect(result.isFailure, isTrue);
      });

      test('rejects whitespace-only', () {
        final result = CoordinateParser.parse('   ');
        expect(result.isFailure, isTrue);
      });

      test('rejects single value (no comma)', () {
        final result = CoordinateParser.parse('35.721903');
        expect(result.isFailure, isTrue);
        expect(result.error, contains('two'));
      });

      test('rejects three values (too many commas)', () {
        final result = CoordinateParser.parse('35.721903,51.334812,extra');
        expect(result.isFailure, isTrue);
        expect(result.error, contains('two'));
      });

      test('rejects empty first field', () {
        final result = CoordinateParser.parse(',51.334812');
        expect(result.isFailure, isTrue);
        expect(result.error, contains('Latitude is empty'));
      });

      test('rejects empty second field', () {
        final result = CoordinateParser.parse('35.721903,');
        expect(result.isFailure, isTrue);
        expect(result.error, contains('Longitude is empty'));
      });

      test('rejects non-numeric latitude', () {
        final result = CoordinateParser.parse('abc,51.334812');
        expect(result.isFailure, isTrue);
        expect(result.error, contains('abc'));
      });

      test('rejects non-numeric longitude', () {
        final result = CoordinateParser.parse('35.721903,xyz');
        expect(result.isFailure, isTrue);
        expect(result.error, contains('xyz'));
      });

      test('rejects mixed valid/invalid', () {
        final result = CoordinateParser.parse('35.721903,not-a-number');
        expect(result.isFailure, isTrue);
      });
    });

    group('invalid inputs - out of range', () {
      test('rejects latitude > 90', () {
        final result = CoordinateParser.parse('91,51.334812');
        expect(result.isFailure, isTrue);
        expect(result.error, contains('91'));
        expect(result.error, contains('[-90, 90]'));
      });

      test('rejects latitude < -90', () {
        final result = CoordinateParser.parse('-91,51.334812');
        expect(result.isFailure, isTrue);
        expect(result.error, contains('[-90, 90]'));
      });

      test('rejects longitude > 180', () {
        final result = CoordinateParser.parse('35.721903,181');
        expect(result.isFailure, isTrue);
        expect(result.error, contains('181'));
        expect(result.error, contains('[-180, 180]'));
      });

      test('rejects longitude < -180', () {
        final result = CoordinateParser.parse('35.721903,-181');
        expect(result.isFailure, isTrue);
        expect(result.error, contains('[-180, 180]'));
      });
    });

    group('invalid inputs - NaN / Infinity', () {
      test('rejects NaN latitude', () {
        final result = CoordinateParser.parse('NaN,51.334812');
        expect(result.isFailure, isTrue);
        expect(result.error, contains('NaN'));
      });

      test('rejects NaN longitude', () {
        final result = CoordinateParser.parse('35.721903,NaN');
        expect(result.isFailure, isTrue);
      });

      test('rejects Infinity latitude', () {
        final result = CoordinateParser.parse('Infinity,51.334812');
        expect(result.isFailure, isTrue);
      });

      test('rejects -Infinity latitude', () {
        final result = CoordinateParser.parse('-Infinity,51.334812');
        expect(result.isFailure, isTrue);
      });

      test('rejects Infinity longitude', () {
        final result = CoordinateParser.parse('35.721903,Infinity');
        expect(result.isFailure, isTrue);
      });

      test('rejects -Infinity longitude', () {
        final result = CoordinateParser.parse('35.721903,-Infinity');
        expect(result.isFailure, isTrue);
      });
    });

    group('repeated calls are independent', () {
      test('parsing valid then invalid does not mutate state', () {
        final r1 = CoordinateParser.parse('35.721903,51.334812');
        expect(r1.isSuccess, isTrue);

        final r2 = CoordinateParser.parse('invalid');
        expect(r2.isFailure, isTrue);
        expect(r1.isSuccess, isTrue); // r1 still valid
      });
    });
  });

  group('formatLocationForSms', () {
    test('formats coordinates correctly', () {
      const location = LatLng(latitude: 35.721903, longitude: 51.334812);
      expect(formatLocationForSms(location), equals('35.721903,51.334812'));
    });

    test('formats negative coordinates', () {
      const location = LatLng(latitude: -35.721903, longitude: -51.334812);
      expect(formatLocationForSms(location), equals('-35.721903,-51.334812'));
    });

    test('formats integer coordinates without decimal point', () {
      const location = LatLng(latitude: 45.0, longitude: 120.0);
      expect(formatLocationForSms(location), equals('45.0,120.0'));
    });

    test('SMS payload contains only LAT,LNG — no metadata', () {
      const location = LatLng(latitude: 35.721903, longitude: 51.334812);
      final payload = formatLocationForSms(location);
      // Ensure no extra characters (no newline, no spaces, no metadata)
      expect(payload, isNot(contains(' ')));
      expect(payload, isNot(contains('\n')));
      expect(payload, isNot(contains('lat')));
      expect(payload, isNot(contains('lng')));
      expect(payload, isNot(contains('timestamp')));
      expect(payload, isNot(contains('client')));
    });

    test('payload conforms to LAT,LNG protocol', () {
      const location = LatLng(latitude: 35.721903, longitude: 51.334812);
      final payload = formatLocationForSms(location);
      final parts = payload.split(',');
      expect(parts.length, equals(2));
      expect(double.tryParse(parts[0]), equals(35.721903));
      expect(double.tryParse(parts[1]), equals(51.334812));
    });
  });
}
