import 'package:flutter_test/flutter_test.dart';
import 'package:locyab/domain/app_mode.dart';

void main() {
  group('AppMode', () {
    test('has client and server values', () {
      expect(AppMode.values, contains(AppMode.client));
      expect(AppMode.values, contains(AppMode.server));
      expect(AppMode.values.length, equals(2));
    });

    test('client display name', () {
      expect(AppMode.client.displayName, equals('Client'));
    });

    test('server display name', () {
      expect(AppMode.server.displayName, equals('Server'));
    });

    test('client description', () {
      expect(
        AppMode.client.description,
        contains('Send'),
      );
    });

    test('server description', () {
      expect(
        AppMode.server.description,
        contains('Receive'),
      );
    });
  });
}
