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
  static CoordinateParseResult parse(String? input) {
    if (input == null || input.trim().isEmpty) {
      return CoordinateParseResult.failure('Input must not be null or empty');
    }

    // Handle whitespace-only
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return CoordinateParseResult.failure('Input is empty');
    }

    final parts = trimmed.split(',');
    if (parts.length != 2) {
      return CoordinateParseResult.failure(
        'Expected exactly two comma-separated values, got ${parts.length}',
      );
    }

    final latStr = parts[0].trim();
    final lngStr = parts[1].trim();

    if (latStr.isEmpty) {
      return CoordinateParseResult.failure('Latitude is empty');
    }
    if (lngStr.isEmpty) {
      return CoordinateParseResult.failure('Longitude is empty');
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
        'Latitude $lat is out of range [-90, 90]',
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
        'Longitude $lng is out of range [-180, 180]',
      );
    }

    return CoordinateParseResult.ok(LatLng(latitude: lat, longitude: lng));
  }
}
