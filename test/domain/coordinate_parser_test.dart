import 'package:flutter_test/flutter_test.dart';
import 'package:locyab/domain/coordinate_parser.dart';
import 'package:locyab/domain/lat_lng.dart';

void main() {
  group('CoordinateParser', () {
    group('valid inputs', () {
      test('parses standard lat,lng', () {
        final result = CoordinateParser.parse('35.721903,51.334812');
        expect(result.isSuccess, isTrue);
        expect(result.value!.latitude, 35.721903);
        expect(result.value!.longitude, 51.334812);
      });

      test('parses with surrounding whitespace', () {
        final result = CoordinateParser.parse('  35.0  ,  51.0  ');
        expect(result.isSuccess, isTrue);
        expect(result.value!.latitude, 35.0);
        expect(result.value!.longitude, 51.0);
      });

      test('parses negative coordinates', () {
        final result = CoordinateParser.parse('-35.0,-51.0');
        expect(result.isSuccess, isTrue);
        expect(result.value!.latitude, -35.0);
        expect(result.value!.longitude, -51.0);
      });

      test('parses boundary latitude', () {
        final result = CoordinateParser.parse('90,0');
        expect(result.isSuccess, isTrue);
        expect(result.value!.latitude, 90.0);
      });

      test('parses boundary longitude', () {
        final result = CoordinateParser.parse('0,180');
        expect(result.isSuccess, isTrue);
        expect(result.value!.longitude, 180.0);
      });

      test('parses negative boundary values', () {
        final result = CoordinateParser.parse('-90,-180');
        expect(result.isSuccess, isTrue);
        expect(result.value!.latitude, -90.0);
        expect(result.value!.longitude, -180.0);
      });
    });

    group('invalid inputs', () {
      test('rejects empty string', () {
        final result = CoordinateParser.parse('');
        expect(result.isFailure, isTrue);
        expect(result.error, contains('empty'));
      });

      test('rejects whitespace-only string', () {
        final result = CoordinateParser.parse('   ');
        expect(result.isFailure, isTrue);
      });

      test('rejects single value', () {
        final result = CoordinateParser.parse('35.0');
        expect(result.isFailure, isTrue);
        expect(result.error, contains('two comma-separated'));
      });

      test('rejects three values', () {
        final result = CoordinateParser.parse('35,51,10');
        expect(result.isFailure, isTrue);
      });

      test('rejects empty latitude', () {
        final result = CoordinateParser.parse(',51.0');
        expect(result.isFailure, isTrue);
        expect(result.error, contains('empty'));
      });

      test('rejects empty longitude', () {
        final result = CoordinateParser.parse('35.0,');
        expect(result.isFailure, isTrue);
        expect(result.error, contains('empty'));
      });

      test('rejects non-numeric latitude', () {
        final result = CoordinateParser.parse('abc,51.0');
        expect(result.isFailure, isTrue);
        expect(result.error, contains('not a valid number'));
      });

      test('rejects non-numeric longitude', () {
        final result = CoordinateParser.parse('35.0,xyz');
        expect(result.isFailure, isTrue);
      });

      test('rejects latitude too high', () {
        final result = CoordinateParser.parse('91,0');
        expect(result.isFailure, isTrue);
        expect(result.error, contains('91'));
      });

      test('rejects latitude too low', () {
        final result = CoordinateParser.parse('-91,0');
        expect(result.isFailure, isTrue);
      });

      test('rejects longitude too high', () {
        final result = CoordinateParser.parse('0,181');
        expect(result.isFailure, isTrue);
      });

      test('rejects longitude too low', () {
        final result = CoordinateParser.parse('0,-181');
        expect(result.isFailure, isTrue);
      });

      test('rejects NaN latitude', () {
        final result = CoordinateParser.parse('NaN,0');
        expect(result.isFailure, isTrue);
      });

      test('rejects Infinity latitude', () {
        final result = CoordinateParser.parse('Infinity,0');
        expect(result.isFailure, isTrue);
      });

      test('rejects Infinity longitude', () {
        final result = CoordinateParser.parse('0,Infinity');
        expect(result.isFailure, isTrue);
      });

      test('rejects comma as decimal separator', () {
        final result = CoordinateParser.parse('35,5,51,5');
        expect(result.isFailure, isTrue);
      });
    });
  });

  group('CoordinateParseResult', () {
    test('success result has value', () {
      final result = CoordinateParseResult.ok(
        const LatLng(latitude: 10.0, longitude: 20.0),
      );
      expect(result.isSuccess, isTrue);
      expect(result.isFailure, isFalse);
      expect(result.value, isNotNull);
    });

    test('failure result has error', () {
      final result = CoordinateParseResult.failure('bad input');
      expect(result.isFailure, isTrue);
      expect(result.isSuccess, isFalse);
      expect(result.error, equals('bad input'));
    });
  });
}
