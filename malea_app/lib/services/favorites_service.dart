import 'package:cloud_firestore/cloud_firestore.dart';
import 'places_service.dart';

class FavoriteService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Favorites are stored in: users/{userId}/favorites/{placeId}
  CollectionReference<Map<String, dynamic>> _getFavoritesCol(String userId) {
    return _firestore.collection('users').doc(userId).collection('favorites');
  }

  Future<void> toggleFavorite(String userId, Place place) async {
    final docRef = _getFavoritesCol(userId).doc(place.id);
    final doc = await docRef.get();

    if (doc.exists) {
      await docRef.delete();
    } else {
      await docRef.set(place.toMap());
    }
  }

  Stream<List<Place>> getFavoritesStream(String userId) {
    return _getFavoritesCol(userId).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => Place.fromFirestore(doc.data())).toList();
    });
  }

  Future<List<Place>> getFavoritesList(String userId) async {
    final snapshot = await _getFavoritesCol(userId).get();
    return snapshot.docs.map((doc) => Place.fromFirestore(doc.data())).toList();
  }

  /// Deletes all favorites for a user
  Future<void> deleteAllFavorites(String userId) async {
    final favorites = await _getFavoritesCol(userId).get();
    final batch = _firestore.batch();
    for (var doc in favorites.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}
