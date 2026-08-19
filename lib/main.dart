import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'application/application_runtime.dart';
import 'domain/app_mode.dart';
import 'domain/transmission_interval.dart';
import 'services/location_service.dart';
import 'services/sms_service.dart';
import 'services/geolocator_location_service.dart';
import 'services/android_sms_service.dart';
import 'services/shared_preferences_persistence.dart';
import 'services/geolocator_provider.dart';
import 'ui/screens.dart';
import 'services/persistence_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final persistence = SharedPreferencesPersistenceService(prefs);
  final locationService = GeolocatorLocationService(persistence: persistence);
  final smsService = AndroidSmsService(FakeSmsPlatformAdapter());

  runApp(
    LocyabApp(
      persistence: persistence,
      locationService: locationService,
      smsService: smsService,
    ),
  );
}

class LocyabApp extends StatelessWidget {
  final PersistenceService persistence;
  final LocationService locationService;
  final SmsService smsService;

  const LocyabApp({
    super.key,
    required this.persistence,
    required this.locationService,
    required this.smsService,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Locyab',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: LocyabHomeScreen(
        application: ApplicationRuntime(
          locationService: locationService,
          smsService: smsService,
          persistence: persistence,
        ),
      ),
    );
  }
}
