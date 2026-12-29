import 'dart:convert';
import 'package:http/http.dart' as http;

class Place {
  final String id;
  final String name;
  final double lat;
  final double lng;
  final String? address;
  final double? rating;
  final int? userRatingsTotal;
  final bool? openNow;
  final String? photoReference;
  final List<String> types;
  
  // New contact fields
  String? phoneNumber;
  String? website;

  Place({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
    this.address,
    this.rating,
    this.userRatingsTotal,
    this.openNow,
    this.photoReference,
    this.types = const [],
    this.phoneNumber,
    this.website,
  });

  factory Place.fromJson(Map<String, dynamic> json) {
    final location = json['geometry']?['location'] ?? {};
    return Place(
      id: json['place_id'],
      name: json['name'],
      lat: (location['lat'] as num?)?.toDouble() ?? 0.0,
      lng: (location['lng'] as num?)?.toDouble() ?? 0.0,
      address: json['vicinity'] ?? json['address'],
      rating: (json['rating'] as num?)?.toDouble(),
      userRatingsTotal: json['user_ratings_total'],
      openNow: json['opening_hours']?['open_now'],
      photoReference: (json['photos'] != null && json['photos'].isNotEmpty)
          ? json['photos'][0]['photo_reference']
          : json['photoReference'],
      types: List<String>.from(json['types'] ?? []),
      phoneNumber: json['formatted_phone_number'],
      website: json['website'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'lat': lat,
      'lng': lng,
      'address': address,
      'rating': rating,
      'user_ratings_total': userRatingsTotal,
      'openNow': openNow,
      'photoReference': photoReference,
      'types': types,
      'formatted_phone_number': phoneNumber,
      'website': website,
    };
  }

  factory Place.fromFirestore(Map<String, dynamic> map) {
    return Place(
      id: map['id'],
      name: map['name'],
      lat: map['lat'],
      lng: map['lng'],
      address: map['address'],
      rating: map['rating'],
      userRatingsTotal: map['user_ratings_total'],
      openNow: map['openNow'],
      photoReference: map['photoReference'],
      types: List<String>.from(map['types'] ?? []),
      phoneNumber: map['formatted_phone_number'],
      website: map['website'],
    );
  }

  void updateWithDetails(Map<String, dynamic> details) {
    phoneNumber = details['formatted_phone_number'];
    website = details['website'];
  }
}

class PlacesService {
  final String apiKey;

  PlacesService({required this.apiKey});

  /// Main search method. If query is null/empty, searches for "everything" relevant.
  /// If category is provided, focuses on that category with exhaustive aggregation.
  Future<List<Place>> searchNearby(double lat, double lng, {String? query, String? category}) async {
    if (query != null && query.trim().isNotEmpty) {
      // User specific keyword search
      return _fetchFromApi(lat, lng, 'keyword=${Uri.encodeComponent(query)}');
    }

    List<String> queries;

    if (category == 'supermarket') {
      // Super-strict supermarket mode: only official supermarkets ranked by proximity
      queries = ['type=supermarket'];
    } else if (category == 'bakery') {
      // Strict bakery mode
      queries = ['type=bakery'];
    } else if (category == 'hightech') {
      // Multi-tech mode: Electronics + Home Appliances + Malls
      queries = [
        'type=electronics_store',
        'type=home_goods_store',
        'type=shopping_mall',
        'keyword=fnac darty boulanger apple store e.leclerc multimédia'
      ];
    } else if (category == 'electronics') {
      // Precise electronics mode
      queries = ['type=electronics_store', 'keyword=fnac apple boulanger'];
    } else if (category == 'home_appliances') {
      // Precise home appliances mode
      queries = ['type=home_goods_store', 'keyword=darty boulanger castor'];
    } else if (category == 'mode') {
      // Fashion mode: Clothes, shoes, jewelry
      queries = [
        'type=clothing_store',
        'type=shoe_store',
        'type=jewelry_store',
        'keyword=zara h&m galeries lafayette'
      ];
    } else if (category == 'beauty') {
      // Beauty & Health mode
      queries = [
        'type=beauty_salon',
        'type=hair_care',
        'type=pharmacy',
        'type=spa',
        'keyword=cosmétiques'
      ];
    } else if (category == 'professional') {
      // Professional services mode
      queries = [
        'type=doctor',
        'type=lawyer',
        'type=photographer',
        'keyword=développeur expert-comptable'
      ];
    } else if (category == 'restaurant') {
      // Restaurant mode
      queries = [
        'type=restaurant',
        'type=cafe',
        'type=meal_takeaway'
      ];
    } else if (category == 'cafe') {
      // Precise Cafe mode: ensure coffee focus to avoid clubs
      queries = ['type=cafe', 'keyword=café coffee shop espresso'];
    } else if (category == 'fast_food') {
      // Precise Fast Food mode: use restaurant type with strict keywords
      queries = ['type=restaurant', 'keyword=fast food burger sandwich kebab'];
    } else if (category == 'leisure_arcade') {
      // Arcade mode
      queries = ['keyword=arcade room salle de jeux divertissement'];
    } else if (category == 'leisure_climbing') {
      // Climbing mode
      queries = ['keyword=climbing center salle escalade bloc'];
    } else if (category == 'leisure_trampoline') {
      // Trampoline mode
      queries = ['keyword=trampoline park Jump'];
    } else if (category == 'leisure_workout') {
      // Street Workout mode
      queries = ['keyword=street workout park aire musculation tractions'];
    } else if (category == 'leisure_sport') {
      // Gym/Fitness mode
      queries = ['type=gym', 'keyword=fitness club musculation'];
    } else if (category == 'leisure_attraction') {
      // Amusement Park mode
      queries = ['type=amusement_park', 'keyword=parc attraction fête foraine'];
    } else if (category == 'accommodation_hotel') {
      // Valid Hotel mode: lodging type + hotel keyword
      queries = ['type=lodging', 'keyword=hotel luxury palace'];
    } else if (category == 'accommodation_airbnb') {
      // Valid Airbnb/Rentals mode: lodging type + specific keywords
      queries = ['type=lodging', 'keyword=airbnb gîte location'];
    } else if (category == 'accommodation_camping') {
      // Camping mode
      queries = ['type=campground', 'keyword=camping caravaning outdoor'];
    } else if (category != null && category.isNotEmpty) {
      // Dynamic fallback for any specialized Google type (e.g. pharmacy, clothing_store)
      queries = ['type=$category'];
    } else {
      // Default "discovery" mode: aggregate general commerce
      queries = [
        'type=supermarket',
        'type=bakery',
        'type=shopping_mall',
        'type=electronics_store',
      ];
    }

    try {
      final results = await Future.wait(queries.map((q) => _fetchFromApi(lat, lng, q)));
      
      // Flatten the list and deduplicate by place_id
      final Map<String, Place> uniquePlaces = {};
      for (final list in results) {
        for (final place in list) {
          // Programmatic STRICT filtering
          if (category == 'accommodation_hotel') {
            final name = place.name.toLowerCase();
            final isExcluded = name.contains('appartement') || 
                               name.contains('studio') || 
                               name.contains('airbnb') || 
                               name.contains('chambre') ||
                               name.contains('hostel') ||
                               name.contains('guest house');
            
            final isStrictHotel = place.types.contains('hotel') || 
                                 place.types.contains('motel') || 
                                 place.types.contains('resort_hotel') ||
                                 name.contains('hotel') || 
                                 name.contains('hôtel') || 
                                 name.contains('palace') ||
                                 name.contains('resort');

            if (!isExcluded && isStrictHotel) {
              uniquePlaces[place.id] = place;
            }
          } else {
            uniquePlaces[place.id] = place;
          }
        }
      }
      
      return uniquePlaces.values.toList();
    } catch (e) {
      print('Error fetching multi-category places: $e');
      return [];
    }
  }

  /// Fetches address suggestions as the user types
  Future<List<String>> getAutocomplete(String input) async {
    if (input.isEmpty) return [];

    final String url =
        'https://maps.googleapis.com/maps/api/place/autocomplete/json?'
        'input=${Uri.encodeComponent(input)}'
        '&types=geocode|establishment'
        '&language=fr'
        '&key=$apiKey';

    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List predictions = data['predictions'] ?? [];
        return predictions.map((item) => item['description'] as String).toList();
      }
    } catch (e) {
      print('Error in getAutocomplete: $e');
    }
    return [];
  }

  Future<List<Place>> _fetchFromApi(double lat, double lng, String queryParams) async {
    final String url =
        'https://maps.googleapis.com/maps/api/place/nearbysearch/json?'
        'location=$lat,$lng'
        '&rankby=distance' // Prioritize proximity and accuracy over 10km radius
        '&$queryParams'
        '&key=$apiKey';

    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List results = data['results'] ?? [];
        return results.map((item) => Place.fromJson(item)).toList();
      }
    } catch (e) {
      print('Error in _fetchFromApi: $e');
    }
    return [];
  }

  Future<Map<String, dynamic>> getPlaceDetails(String placeId) async {
    final String url =
        'https://maps.googleapis.com/maps/api/place/details/json?'
        'place_id=$placeId'
        '&fields=formatted_phone_number,international_phone_number,website,url'
        '&key=$apiKey';

    try {
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final result = data['result'] ?? {};
        // Fallback for phone: use international if formatted is missing
        if (result['formatted_phone_number'] == null) {
          result['formatted_phone_number'] = result['international_phone_number'];
        }
        // Fallback for website: use google maps url if official website is missing
        if (result['website'] == null) {
          result['website'] = result['url'];
        }
        return result;
      } else {
        throw Exception('Failed to load place details: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching place details for $placeId: $e');
      return {};
    }
  }

  /// Fetches a full Place object from the Details API
  Future<Place?> getPlaceById(String placeId) async {
    final String url =
        'https://maps.googleapis.com/maps/api/place/details/json?'
        'place_id=$placeId'
        '&fields=place_id,name,geometry,formatted_address,vicinity,rating,user_ratings_total,opening_hours,photos,formatted_phone_number,website'
        '&key=$apiKey';

    try {
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final result = data['result'];
        if (result != null) {
          return Place.fromJson(result);
        }
      }
    } catch (e) {
      print('Error fetching full place by ID: $e');
    }
    return null;
  }

  String getPhotoUrl(String photoReference, {int maxWidth = 400}) {
    return 'https://maps.googleapis.com/maps/api/place/photo?'
        'maxwidth=$maxWidth'
        '&photo_reference=$photoReference'
        '&key=$apiKey';
  }
}
