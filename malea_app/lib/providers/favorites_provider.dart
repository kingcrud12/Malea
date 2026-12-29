import 'dart:async';
import 'package:flutter/foundation.dart';
import '../services/favorites_service.dart';
import '../services/places_service.dart';
import '../services/social_service.dart';
import '../data/../config/app_config.dart';

class SharedPlace {
  final Place place;
  final String fromName;
  SharedPlace({required this.place, required this.fromName});
}

class FavoritesProvider with ChangeNotifier {
  final FavoriteService _favoriteService = FavoriteService();
  List<Place> _favorites = [];
  Map<String, SharedPlace> _sharedPlaces = {}; // id -> SharedPlace
  Place?
  _sharedPlace; // Keep for backward compatibility or single view if needed
  StreamSubscription? _subscription;
  String? _currentUserId;
  bool _isSyncing = false;

  List<Place> get favorites => _favorites;
  Map<String, SharedPlace> get sharedPlaces => _sharedPlaces;
  Place? get sharedPlace => _sharedPlace;
  bool get isSyncing => _isSyncing;

  void addSharedPlace(Place place, String fromName) {
    _sharedPlaces[place.id] = SharedPlace(place: place, fromName: fromName);
    notifyListeners();
  }

  Future<void> syncSharedPlaces(String uid) async {
    _isSyncing = true;
    notifyListeners();

    try {
      final notifications = await SocialService().getSharedPlacesNotifications(
        uid,
      );
      if (notifications.isEmpty) {
        if (kDebugMode)
          print('FAVORITES: ℹ️ Aucune notification de partage pour $uid');
        _isSyncing = false;
        notifyListeners();
        return;
      }

      if (kDebugMode)
        print(
          'FAVORITES: 🔎 Sync-Import démarrée. ${notifications.length} partage(s) trouvé(s) pour l\'UID: $uid',
        );

      for (var doc in notifications) {
        final data = doc.data();
        final String? placeId = data['placeId'];
        final String? fromUid = data['fromUid'];
        final String? fromName = data['fromName'];

        final bool alreadyInMyFavorites = _favorites.any(
          (f) => f.id == placeId,
        );
        final bool isFromMe = fromUid != null && fromUid == uid;

        if (placeId != null && !alreadyInMyFavorites && !isFromMe) {
          // 1. Check if the user previously deleted/ignored this shared place
          final wasDeleted = await SocialService().wasShareDeleted(
            uid,
            placeId,
          );
          if (wasDeleted) {
            if (kDebugMode)
              print(
                'FAVORITES: 🚫 Lieu $placeId ignoré (déjà supprimé par l\'user)',
              );
            continue;
          }

          // 2. Automatically "Import" shared place into own favorites collection
          final place = await PlacesService(
            apiKey: AppConfig.googlePlacesApiKey,
          ).getPlaceById(placeId);
          if (place != null) {
            if (kDebugMode)
              print(
                'FAVORITES: 📥 Importation de "${place.name}" ($placeId) partagé par $fromName ($fromUid)',
              );

            await _favoriteService.toggleFavorite(uid, place);
            await SocialService().deleteSharedNotification(uid, placeId);

            // Incrementally fetch to show progress
            await fetchFavorites(uid);
          }
        } else {
          if (kDebugMode && placeId != null) {
            print(
              'FAVORITES: ⏭️ Saut du lieu $placeId (Déjà en fav: $alreadyInMyFavorites, De moi: $isFromMe)',
            );
          }
        }
      }
    } catch (e) {
      if (kDebugMode) print('FAVORITES: ❌ Erreur lors de la synchro : $e');
    } finally {
      _isSyncing = false;
      notifyListeners();
      // Final sync to be sure
      await fetchFavorites(uid);
      if (kDebugMode) print('FAVORITES: 🏁 Synchro terminée pour $uid');
    }
  }

  void setTemporarySharedPlace(Place place) {
    _sharedPlace = place;
    notifyListeners();
  }

  Future<void> fetchFavorites(String userId) async {
    final favs = await _favoriteService.getFavoritesList(userId);
    _favorites = favs;
    notifyListeners();
  }

  bool isFavorite(String placeId) {
    return _favorites.any((p) => p.id == placeId);
  }

  /// Called via ProxyProvider when Auth state changes
  void updateUserId(String? userId) {
    if (_currentUserId == userId) return;

    if (kDebugMode)
      print(
        'FAVORITES: 🔄 Changement d\'UID : $_currentUserId -> $userId. Nettoyage de l\'état.',
      );

    _currentUserId = userId;
    _subscription?.cancel();

    // 🧼 IMMEDIATE CLEANING to avoid inter-session ghosting
    _favorites = [];
    _sharedPlaces = {};
    _sharedPlace = null;
    notifyListeners();

    if (userId != null) {
      _subscription = _favoriteService.getFavoritesStream(userId).listen((
        favs,
      ) {
        if (kDebugMode)
          print(
            'FAVORITES: 📡 Réception de ${favs.length} favoris pour $userId',
          );
        _favorites = favs;
        notifyListeners();
      });
    }
  }

  Future<void> toggleFavorite(Place place) async {
    if (_currentUserId == null) return;

    // If we are REMOVING a favorite, we also mark it as "deleted share"
    // to prevent any background re-sync from bringing it back
    final exists = _favorites.any((p) => p.id == place.id);
    if (exists) {
      await SocialService().markShareAsDeleted(_currentUserId!, place.id);
    }

    await _favoriteService.toggleFavorite(_currentUserId!, place);
  }

  Future<void> removeMultipleFavorites(List<String> placeIds) async {
    if (_currentUserId == null || placeIds.isEmpty) return;

    for (final id in placeIds) {
      try {
        final place = _favorites.firstWhere((p) => p.id == id);
        await SocialService().markShareAsDeleted(_currentUserId!, id);
        await _favoriteService.toggleFavorite(_currentUserId!, place);
      } catch (e) {
        if (kDebugMode)
          print('FAVORITES: ⚠️ Erreur lors de la suppression de $id : $e');
      }
    }

    // Final fetch to update local state
    await fetchFavorites(_currentUserId!);
  }

  Future<void> removeSharedPlace(String placeId) async {
    if (_currentUserId == null) return;

    // 1. Remove from local state
    if (_sharedPlaces.containsKey(placeId)) {
      _sharedPlaces.remove(placeId);
      notifyListeners();
    }

    // 2. Remove from Firestore (Notifications)
    await SocialService().deleteSharedNotification(_currentUserId!, placeId);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
