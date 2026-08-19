import 'package:flutter_test/flutter_test.dart';
import 'package:locyab/domain/app_mode.dart';

void main() {
  group('AppMode', () {
    test('has exactly two modes', () {
      expect(AppMode.values, hasLength(2));
      expect(AppMode.values, contains(AppMode.client));
      expect(AppMode.values, contains(AppMode.server));
    });

    test('client has correct display name', () {
      expect(AppMode.client.displayName, equals('Client'));
    });

    test('server has correct display name', () {
      expect(AppMode.server.displayName, equals('Server'));
    });

    test('client has correct description', () {
      expect(AppMode.client.description, contains('Send'));
      expect(AppMode.client.description, contains('SMS'));
    });

    test('server has correct description', () {
      expect(AppMode.server.description, contains('Receive'));
      expect(AppMode.server.description, contains('SMS'));
    });

    test('modes are distinct', () {
      expect(AppMode.client, isNot(equals(AppMode.server)));
    });

    test('extension works on all modes', () {
      for (final mode in AppMode.values) {
        expect(mode.displayName, isNotEmpty);
        expect(mode.description, isNotEmpty);
      }
    });
  });
}
