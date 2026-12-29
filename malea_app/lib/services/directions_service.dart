import 'dart:convert';
import 'package:http/http.dart' as http;

class DirectionsResult {
  final String durationText;
  final int durationValue; // en secondes
  final String distanceText;

  DirectionsResult({
    required this.durationText,
    required this.durationValue,
    required this.distanceText,
  });
}

class DirectionsService {
  final String apiKey;

  DirectionsService({required this.apiKey});

  /// Calcule l'itinéraire entre deux points selon un mode de transport
  /// Modes : driving (Vroum 🚗), walking (Marche 👟), bicycling (Velo 🚲), transit (Bus 🚌)
  Future<DirectionsResult?> getDirections({
    required double originLat,
    required double originLng,
    required double destLat,
    required double destLng,
    String mode = 'driving',
  }) async {
    final String url =
        'https://maps.googleapis.com/maps/api/directions/json?'
        'origin=$originLat,$originLng'
        '&destination=$destLat,$destLng'
        '&mode=$mode'
        '&key=$apiKey';

    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'OK') {
          final leg = data['routes'][0]['legs'][0];
          return DirectionsResult(
            durationText: leg['duration']['text'],
            durationValue: leg['duration']['value'],
            distanceText: leg['distance']['text'],
          );
        } else {
          print('Directions API Error: ${data['status']} - ${data['error_message']}');
        }
      }
    } catch (e) {
      print('Error fetching directions: $e');
    }
    return null;
  }
}
