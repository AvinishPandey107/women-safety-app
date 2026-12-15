import 'package:flutter_test/flutter_test.dart';
import 'package:women_safety_app/services/location_service.dart';
import 'package:women_safety_app/utils/nearby_places_map_links.dart';

void main() {
  final location = LocationSnapshot(
    latitude: 28.6139,
    longitude: 77.2090,
    speedMetersPerSecond: 0,
    headingDegrees: 0,
    timestamp: DateTime(2026, 12, 16),
    isCached: false,
  );

  test('Android map link anchors the search at the supplied coordinates', () {
    final Uri link = NearbyPlacesMapLinks.android(location, 'police station');

    expect(link.scheme, 'geo');
    expect(link.path, '28.6139,77.209');
    expect(link.queryParameters['q'], 'police station');
  });

  test('Google Maps fallback contains a search term and coordinate center', () {
    final Uri link = NearbyPlacesMapLinks.web(location, 'bus station');

    expect(link.scheme, 'https');
    expect(link.host, 'www.google.com');
    expect(link.path, '/maps/search/');
    expect(link.queryParameters['api'], '1');
    expect(link.queryParameters['query'], 'bus station');
    expect(link.queryParameters['center'], '28.6139,77.209');
  });
}
