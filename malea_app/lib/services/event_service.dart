import 'dart:math';
import 'dart:convert';
import 'package:http/http.dart' as http;

class Event {
  final String id;
  final String title;
  final String description;
  final DateTime date;
  final String locationName;
  final double latitude;
  final double longitude;
  final String imageUrl;
  final String siteUrl;

  Event({
    required this.id,
    required this.title,
    required this.description,
    required this.date,
    required this.locationName,
    required this.latitude,
    required this.longitude,
    required this.imageUrl,
    required this.siteUrl,
  });
}

class EventService {
  static const String _baseUrl = 'https://opendata.paris.fr/api/explore/v2.1/catalog/datasets/que-faire-a-paris-/records';

  /// Get up to 4 events within radius (km) and date >= now
  Future<List<Event>> getLocalEvents(double userLat, double userLon, {double radiusKm = 100}) async {
    try {
      // 1. Fetch more records to ensure we find enough within radius
      final response = await http.get(Uri.parse('$_baseUrl?limit=20&order_by=date_start%20desc'));
      
      if (response.statusCode != 200) return [];

      final data = json.decode(response.body);
      final List results = data['results'] ?? [];
      final now = DateTime.now();

      final List<Event> events = [];

      for (var item in results) {
        try {
          // Date Parsing (format expected: 2024-04-10T19:30:00+02:00)
          final String? dateEndStr = item['date_end'];
          if (dateEndStr == null) continue;
          
          final dateEnd = DateTime.parse(dateEndStr);
          if (dateEnd.isBefore(now)) continue;

          // Lat/Lon Extraction
          final latlon = item['lat_lon'];
          if (latlon == null || latlon['lat'] == null || latlon['lon'] == null) continue;
          
          final double lat = latlon['lat'].toDouble();
          final double lon = latlon['lon'].toDouble();

          // Distance Check
          final dist = _calculateDistance(userLat, userLon, lat, lon);
          if (dist > radiusKm) continue;

          // Mapping
          events.add(Event(
            id: item['id'] ?? Random().nextInt(1000).toString(),
            title: item['title'] ?? 'Événement',
            description: item['lead_text'] ?? item['description'] ?? '',
            date: dateEnd,
            locationName: item['address_name'] ?? 'Lieu non spécifié',
            latitude: lat,
            longitude: lon,
            imageUrl: item['cover_url'] ?? '',
            siteUrl: item['url'] ?? 'https://www.paris.fr',
          ));

          if (events.length >= 4) break;
        } catch (e) {
          continue; // Skip malformed item
        }
      }

      return events;
    } catch (e) {
      return [];
    }
  }

  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    var p = 0.017453292519943295;
    var c = cos;
    var a = 0.5 - c((lat2 - lat1) * p) / 2 + 
        c(lat1 * p) * c(lat2 * p) * 
        (1 - c((lon2 - lon1) * p)) / 2;
    return 12742 * asin(sqrt(a));
  }
}
