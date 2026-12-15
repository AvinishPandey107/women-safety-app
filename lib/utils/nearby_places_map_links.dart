import 'package:women_safety_app/services/location_service.dart';

class NearbyPlacesMapLinks {
  const NearbyPlacesMapLinks._();

  static Uri android(LocationSnapshot location, String searchTerm) {
    return Uri.parse(
      'geo:${location.latitude},${location.longitude}'
      '?q=${Uri.encodeQueryComponent(searchTerm)}',
    );
  }

  static Uri web(LocationSnapshot location, String searchTerm) {
    return Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': searchTerm,
      'center': '${location.latitude},${location.longitude}',
    });
  }
}
