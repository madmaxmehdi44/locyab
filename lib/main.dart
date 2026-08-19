import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'application/application_runtime.dart';
import 'domain/app_mode.dart';
import 'domain/lat_lng.dart';
import 'domain/location_data.dart';
import 'domain/transmission_interval.dart';
import 'services/geolocator_location_service.dart';
import 'services/geolocator_provider.dart';
import 'services/shared_preferences_persistence.dart';
import 'services/android_sms_service.dart';
import 'services/sms_service.dart';
import 'ui/screens.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LocyabApp());
}

class LocyabApp extends StatefulWidget {
  const LocyabApp({super.key});

  @override
  State<LocyabApp> createState() => _LocyabAppState();
}

class _LocyabAppState extends State<LocyabApp> {
  ApplicationRuntime? _app;

  @override
  void initState() {
    super.initState();
    _initApp();
  }

  Future<void> _initApp() async {
    final prefs = await SharedPreferences.getInstance();
    final persistence = SharedPreferencesPersistenceService(prefs);

    final locationService = GeolocatorLocationService(
      persistence: persistence,
    );

    final smsService = AndroidSmsService(
      FakeSmsPlatformAdapter(),
    );

    final app = ApplicationRuntime(
      locationService: locationService,
      smsService: smsService,
      persistence: persistence,
    );

    setState(() {
      _app = app;
    });

    await app.initialize();
  }

  @override
  void dispose() {
    _app?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_app == null) {
      return const MaterialApp(
        home: Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return MaterialApp(
      title: 'Locyab',
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple)),
      home: _buildHome(),
    );
  }

  Widget _buildHome() {
    final state = _app!.state;
    switch (state.mode) {
      case AppMode.client:
        return ClientScreen(app: _app!);
      case AppMode.server:
        return ServerScreen(app: _app!);
    }
  }
}