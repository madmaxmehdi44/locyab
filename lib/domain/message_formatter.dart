import 'lat_lng.dart';

/// Formats a [LatLng] as a "LAT,LNG" string for SMS transmission.
///
/// The current Locyab SMS protocol payload is exactly:
/// LAT,LNG
///
/// Example: 35.721903,51.334812
///
/// No encryption, metadata, Client IDs, timestamps, or JSON are included.
String formatLocationForSms(LatLng location) {
  return '${location.latitude},${location.longitude}';
}
