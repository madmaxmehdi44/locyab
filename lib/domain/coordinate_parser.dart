import 'lat_lng.dart';

/// Parses a [LatLng] from a string in the format "LAT,LNG".
///
/// Expected format: two numeric values separated by a comma.
/// Whitespace around values is allowed.
///
/// Validation:
/// - Exactly two numeric fields
/// - Latitude in [-90, 90]
/// - Longitude in [-180, 180]
/// - Rejects NaN, infinity, empty strings, malformed input
class CoordinateParser {
  static CoordinateParseResult parse(String input) {
    if (input.isEmpty) {
      return CoordinateParseResult.failure(
        'Input must not be empty',
      );
    }

    final trimmed = input.trim();
    final parts = trimmed.split(',');
    if (parts.length != 2) {
      return CoordinateParseResult.failure(
        'Expected exactly two comma-separated values',
      );
    }

    final latStr = parts[0].trim();
    final lngStr = parts[1].trim();

    if (latStr.isEmpty || lngStr.isEmpty) {
      return CoordinateParseResult.failure(
        'Latitude and longitude must not be empty',
      );
    }

    final lat = double.tryParse(latStr);
    if (lat == null) {
      return CoordinateParseResult.failure(
        'Latitude "$latStr" is not a valid number',
      );
    }
    if (lat.isNaN || lat.isInfinite) {
      return CoordinateParseResult.failure(
        'Latitude must not be NaN or infinite',
      );
    }
    if (lat < -90 || lat > 90) {
      return CoordinateParseResult.failure(
        'Latitude $lat is outside [-90, 90]',
      );
    }

    final lng = double.tryParse(lngStr);
    if (lng == null) {
      return CoordinateParseResult.failure(
        'Longitude "$lngStr" is not a valid number',
      );
    }
    if (lng.isNaN || lng.isInfinite) {
      return CoordinateParseResult.failure(
        'Longitude must not be NaN or infinite',
      );
    }
    if (lng < -180 || lng > 180) {
      return CoordinateParseResult.failure(
        'Longitude $lng is outside [-180, 180]',
      );
    }

    return CoordinateParseResult.ok(LatLng(latitude: lat, longitude: lng));
  }
}
