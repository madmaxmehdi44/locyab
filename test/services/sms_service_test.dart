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
  });
}
