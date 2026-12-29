import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../models/notification_model.dart';
import '../models/invite_model.dart';

class SocialService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collections Info:
  // - invites: { fromUid, fromName, toEmail, status, createdAt }
  // - friends: { uids: [uid1, uid2], since }
  // - notifications: { toUid, message, type, read, createdAt, fromUid, fromName }

  /// Internal helper to create a standardized notification
  Future<void> _addNotification({
    required String toUid,
    required String message,
    required String type,
    String? fromUid,
    String? fromName,
    WriteBatch? batch,
  }) async {
    final data = {
      'toUid': toUid,
      'fromUid': fromUid,
      'fromName': fromName,
      'message': message,
      'type': type,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    };

    if (batch != null) {
      final docRef = _firestore.collection('notifications').doc();
      batch.set(docRef, data);
    } else {
      await _firestore.collection('notifications').add(data);
    }
    
    if (kDebugMode) print('SOCIAL: 🔔 Notification créée ($type) pour $toUid');
  }

  /// Finds a user by their phone number in Firestore
  Future<UserModel?> findUserByPhoneNumber(String phoneNumber) async {
    final cleanPhone = phoneNumber.trim();
    if (kDebugMode) print('SOCIAL: 🔎 Recherche d\'utilisateur par téléphone : $cleanPhone');
    
    try {
      final snapshot = await _firestore
          .collection('users')
          .where('phoneNumber', isEqualTo: cleanPhone)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return UserModel.fromMap(snapshot.docs.first.data());
      }
      return null;
    } catch (e) {
      if (kDebugMode) print('SOCIAL: ❌ Erreur lors de la recherche par téléphone : $e');
      return null;
    }
  }

  /// Finds a user by their email in Firestore
  Future<UserModel?> findUserByEmail(String email) async {
    final cleanEmail = email.toLowerCase().trim();
    if (kDebugMode) print('SOCIAL: 🔎 Recherche d\'utilisateur par email : $cleanEmail');
    
    try {
      final snapshot = await _firestore
          .collection('users')
          .where('email', isEqualTo: cleanEmail)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return UserModel.fromMap(snapshot.docs.first.data());
      }
      return null;
    } catch (e) {
      if (kDebugMode) print('SOCIAL: ❌ Erreur lors de la recherche par email : $e');
      return null;
    }
  }

  /// Finds a user by their pseudo in Firestore
  Future<UserModel?> findUserByPseudo(String pseudo) async {
    final cleanPseudo = pseudo.trim(); // Assume direct match for now, could use lowercase if stored that way
    if (kDebugMode) print('SOCIAL: 🔎 Recherche d\'utilisateur par pseudo : $cleanPseudo');
    
    try {
      final snapshot = await _firestore
          .collection('users')
          .where('pseudo', isEqualTo: cleanPseudo)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return UserModel.fromMap(snapshot.docs.first.data());
      }
      return null;
    } catch (e) {
      if (kDebugMode) print('SOCIAL: ❌ Erreur lors de la recherche par pseudo : $e');
      return null;
    }
  }

  /// Sends a friend request to a user found by pseudo
  Future<void> inviteByPseudo({
    required String fromUid,
    required String fromName,
    required String toPseudo,
  }) async {
    final targetUser = await findUserByPseudo(toPseudo);
    
    if (targetUser == null) {
      throw Exception('aucun compte associé à ce pseudo');
    }

    if (targetUser.uid == fromUid) {
      throw Exception('Vous ne pouvez pas vous inviter vous-même.');
    }

    await sendDirectFriendRequest(
      fromUid: fromUid,
      fromName: fromName,
      toUid: targetUser.uid,
    );
  }

  /// Sends a friend request to a user found by phone number
  Future<void> inviteByPhoneNumber({
    required String fromUid,
    required String fromName,
    required String toPhoneNumber,
  }) async {
    final targetUser = await findUserByPhoneNumber(toPhoneNumber);
    
    if (targetUser == null) {
      throw Exception('aucun compte associé à ce numéro de téléphone');
    }

    if (targetUser.uid == fromUid) {
      throw Exception('Vous ne pouvez pas vous inviter vous-même.');
    }

    await sendDirectFriendRequest(
      fromUid: fromUid,
      fromName: fromName,
      toUid: targetUser.uid,
    );
  }

  /// Sends a friend request to a user found by email
  Future<void> inviteByEmail({
    required String fromUid,
    required String fromName,
    required String toEmail,
  }) async {
    final targetUser = await findUserByEmail(toEmail);
    
    if (targetUser == null) {
      throw Exception('aucun compte associé à cette adresse mail');
    }

    if (targetUser.uid == fromUid) {
      throw Exception('Vous ne pouvez pas vous inviter vous-même.');
    }

    await sendDirectFriendRequest(
      fromUid: fromUid,
      fromName: fromName,
      toUid: targetUser.uid,
    );
  }

  Future<void> sendInvitation(String fromUid, String fromName, String toEmail) async {
    final cleanEmail = toEmail.toLowerCase().trim();
    if (kDebugMode) print('SOCIAL: Envoi d\'une invitation à $cleanEmail de la part de $fromName ($fromUid)');
    
    await _firestore.collection('invites').add({
      'fromUid': fromUid,
      'fromName': fromName,
      'toEmail': cleanEmail,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Sends a direct friend request via UID (used from Discover screen)
  Future<void> sendDirectFriendRequest({
    required String fromUid,
    required String fromName,
    required String toUid,
  }) async {
    // Check if a request already exists to avoid spamming
    final existing = await _firestore
        .collection('notifications')
        .where('fromUid', isEqualTo: fromUid)
        .where('toUid', isEqualTo: toUid)
        .where('type', isEqualTo: 'friend_request')
        .get();

    if (existing.docs.isNotEmpty) {
      if (kDebugMode) print('SOCIAL: ⚠️ Une demande d\'ami existe déjà entre $fromUid et $toUid');
      return;
    }

    await _addNotification(
      toUid: toUid,
      fromUid: fromUid,
      fromName: fromName,
      message: '$fromName souhaite devenir votre ami(e) ! ✨',
      type: 'friend_request',
    );
  }

  /// Automatically validates invitations when a user logs in or signs up
  Future<void> checkPendingInvitations(String currentUid, String currentEmail, String currentName) async {
    final cleanEmail = currentEmail.toLowerCase().trim();
    if (kDebugMode) print('SOCIAL: 🔎 Vérification des invitations pour $cleanEmail (UID: $currentUid)...');
    
    try {
      final querySnapshot = await _firestore
          .collection('invites')
          .where('toEmail', isEqualTo: cleanEmail)
          .where('status', isEqualTo: 'pending')
          .get();

      if (querySnapshot.docs.isEmpty) {
        if (kDebugMode) print('SOCIAL: ℹ️ Aucune invitation en attente pour $cleanEmail');
        return;
      }

      if (kDebugMode) print('SOCIAL: ✨ ${querySnapshot.docs.length} invitation(s) trouvée(s) ! Traitement...');

      for (var doc in querySnapshot.docs) {
        final invite = InviteModel.fromMap(doc.data(), doc.id);

        // 1. Mark the invitation as notified (to avoid duplicate processing)
        await doc.reference.update({'status': 'notified'});

        // 2. Create a notification for the NEW user (friend request)
        final notificationData = {
          'toUid': currentUid,
          'fromUid': invite.fromUid,
          'fromName': invite.fromName,
          'inviteId': invite.id, // Store the specific invitation link
          'message': '${invite.fromName} vous a envoyé une invitation ! Souhaitez-vous devenir ami ?',
          'type': 'friend_request',
          'read': false,
          'createdAt': FieldValue.serverTimestamp(),
        };
        await _firestore.collection('notifications').add(notificationData);
        
        if (kDebugMode) print('SOCIAL: 🔔 Demande d\'ami créée pour $currentUid de la part de ${invite.fromName} (${invite.fromUid})');
      }
      
      if (kDebugMode) print('SOCIAL: 🏁 Fin du traitement des invitations.');
    } catch (e) {
      if (kDebugMode) print('SOCIAL: ❌ Erreur lors de la vérification : $e');
    }
  }

  Stream<int> getUnreadNotificationsCount(String uid) {
    return _firestore
        .collection('notifications')
        .where('toUid', isEqualTo: uid)
        .where('read', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  Stream<List<NotificationModel>> getNotificationsStream(String uid) {
    return _firestore
        .collection('notifications')
        .where('toUid', isEqualTo: uid)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => NotificationModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<void> markAllAsRead(String uid) async {
    final unread = await _firestore
        .collection('notifications')
        .where('toUid', isEqualTo: uid)
        .where('read', isEqualTo: false)
        .get();

    final batch = _firestore.batch();
    for (var doc in unread.docs) {
      batch.update(doc.reference, {'read': true});
    }
    await batch.commit();
  }

  /// Get list of friends UIDs for a user
  Stream<List<String>> getFriendsStream(String uid) {
    return _firestore
        .collection('friends')
        .where('uids', arrayContains: uid)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final List<dynamic> uids = doc.get('uids');
        return uids.firstWhere((id) => id != uid) as String;
      }).toList();
    });
  }

  /// Fetch user profile wrapped in UserModel
  Future<UserModel?> getUserProfile(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (doc.exists && doc.data() != null) {
      return UserModel.fromMap(doc.data()!);
    }
    return null;
  }

  /// Share a specific place with a friend via notification
  Future<void> sharePlace({
    required String fromUid,
    required String fromName,
    required String toUid,
    required String placeId,
    required String placeName,
  }) async {
    await _firestore.collection('notifications').add({
      'toUid': toUid,
      'fromUid': fromUid,
      'message': '$fromName vous a partagé le lieu "$placeName" ! ✨',
      'type': 'place_shared',
      'placeId': placeId,
      'fromName': fromName,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> getSharedPlacesNotifications(String uid) async {
    final query = await _firestore
        .collection('notifications')
        .where('toUid', isEqualTo: uid)
        .where('type', isEqualTo: 'place_shared')
        .get();
    return query.docs;
  }

  /// Deletes place_shared notifications matching toUid and placeId
  Future<void> deleteSharedNotification(String uid, String placeId) async {
    try {
      if (kDebugMode) print('SOCIAL: 🧹 Tentative de suppression du partage $placeId pour l\'user $uid');
      
      final query = await _firestore
          .collection('notifications')
          .where('toUid', isEqualTo: uid)
          .where('type', isEqualTo: 'place_shared')
          .where('placeId', isEqualTo: placeId)
          .get();

      if (query.docs.isEmpty) {
        if (kDebugMode) print('SOCIAL: ⚠️ Aucune notification de partage trouvée pour $placeId. Suppression locale uniquement ?');
        return;
      }

      final batch = _firestore.batch();
      for (var doc in query.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      if (kDebugMode) print('SOCIAL: ✅ ${query.docs.length} notification(s) supprimée(s) avec succès.');
    } catch (e) {
      if (kDebugMode) print('SOCIAL: ❌ Erreur lors de la suppression de la notification de partage : $e');
    }
  }

  /// Registers a place ID as "deleted" for a user so it's never re-imported
  Future<void> markShareAsDeleted(String uid, String placeId) async {
    if (kDebugMode) print('SOCIAL: 🔒 Marquage du lieu $placeId comme SUPPRIMÉ pour $uid');
    await _firestore
        .collection('users')
        .doc(uid)
        .collection('deleted_shares')
        .doc(placeId)
        .set({
      'deletedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Checks if a shared place was previously deleted/ignored by the user
  Future<bool> wasShareDeleted(String uid, String placeId) async {
    final doc = await _firestore
        .collection('users')
        .doc(uid)
        .collection('deleted_shares')
        .doc(placeId)
        .get();
    return doc.exists;
  }

  /// Accept a friend request
  Future<void> acceptFriendRequest({
    required String notificationId,
    required String currentUid,
    required String currentName,
    required String fromUid,
    required String fromName,
    String? inviteId,
  }) async {
    try {
      if (kDebugMode) print('SOCIAL: ✅ Acceptation ATOMIQUE de la demande d\'ami de $fromName ($fromUid)');

      final batch = _firestore.batch();

      // 1. Create the friendship record
      final friendRef = _firestore.collection('friends').doc();
      batch.set(friendRef, {
        'uids': [currentUid, fromUid],
        'since': FieldValue.serverTimestamp(),
      });

      // 2. Delete the original notification
      final notifRef = _firestore.collection('notifications').doc(notificationId);
      batch.delete(notifRef);

      // 3. Update the original invitation for history (if available)
      if (inviteId != null) {
        final inviteRef = _firestore.collection('invites').doc(inviteId);
        batch.update(inviteRef, {'status': 'accepted'});
      }

      // 4. Notify the inviter (original sender) that it was accepted
      await _addNotification(
        batch: batch,
        toUid: fromUid,
        fromUid: currentUid,
        fromName: currentName,
        message: '$currentName a accepté votre demande d\'ami ! ✨',
        type: 'friend_accepted',
      );

      // Execute all at once
      await batch.commit();
      if (kDebugMode) print('SOCIAL: 🏁 Batch d\'acceptation amitié terminé avec succès.');

    } catch (e) {
      if (kDebugMode) print('SOCIAL: ❌ Erreur batch acceptance amitié : $e');
    }
  }

  /// Decline a friend request
  Future<void> declineFriendRequest({
    required String notificationId,
    required String fromUid,
  }) async {
    try {
      if (kDebugMode) print('SOCIAL: ❌ Déclinaison de la demande d\'ami ($fromUid)');

      // 1. Delete notification
      await _firestore.collection('notifications').doc(notificationId).delete();

      // 2. Mark invite as declined
      final inviteQuery = await _firestore
          .collection('invites')
          .where('fromUid', isEqualTo: fromUid)
          .where('status', isEqualTo: 'notified')
          .get();
      
      for (var doc in inviteQuery.docs) {
        await doc.reference.update({'status': 'declined'});
      }
    } catch (e) {
      if (kDebugMode) print('SOCIAL: ❌ Erreur déclinaison amitié : $e');
    }
  }

  /// Delete a friendship record
  Future<void> deleteFriend(String currentUid, String friendUid) async {
    try {
      if (kDebugMode) print('SOCIAL: 🗑️ Suppression de l\'ami $friendUid pour $currentUid');
      
      final query = await _firestore
          .collection('friends')
          .where('uids', arrayContains: currentUid)
          .get();

      final batch = _firestore.batch();
      bool found = false;
      for (var doc in query.docs) {
        final List<dynamic> uids = doc.get('uids');
        if (uids.contains(friendUid)) {
          batch.delete(doc.reference);
          found = true;
          break; // Friendship is unique usually
        }
      }

      if (found) {
        await batch.commit();
        if (kDebugMode) print('SOCIAL: ✅ Amitié supprimée.');
      }
    } catch (e) {
      if (kDebugMode) print('SOCIAL: ❌ Erreur suppression amitié : $e');
    }
  }

  /// Wipe all social data for a user being deleted

  /// Wipe all social data for a user being deleted
  Future<void> wipeUserData(String uid, String? email) async {
    if (kDebugMode) print('SOCIAL: 🧹 Nettoyage intégral pour $uid ($email)');
    
    // 1. Delete notifications sent TO or FROM this user
    try {
      final receivedNotifs = await _firestore.collection('notifications').where('toUid', isEqualTo: uid).get();
      final sentNotifs = await _firestore.collection('notifications').where('fromUid', isEqualTo: uid).get();
      
      final batch = _firestore.batch();
      for (var doc in receivedNotifs.docs) { batch.delete(doc.reference); }
      for (var doc in sentNotifs.docs) { batch.delete(doc.reference); }
      await batch.commit();
      if (kDebugMode) print('SOCIAL: ✅ Notifications de $uid effacées.');
    } catch (e) {
      if (kDebugMode) print('SOCIAL: ⚠️ Erreur lors du nettoyage des notifications : $e');
    }

    // 2. Delete friendships
    try {
      final friendships = await _firestore.collection('friends').where('uids', arrayContains: uid).get();
      final batch = _firestore.batch();
      for (var doc in friendships.docs) { batch.delete(doc.reference); }
      await batch.commit();
      if (kDebugMode) print('SOCIAL: ✅ Amitiés de $uid effacées.');
    } catch (e) {
      if (kDebugMode) print('SOCIAL: ⚠️ Erreur lors du nettoyage des amitiés : $e');
    }

    try {
      final batch = _firestore.batch();
      final sentInvites = await _firestore.collection('invites').where('fromUid', isEqualTo: uid).get();
      for (var doc in sentInvites.docs) { batch.delete(doc.reference); }

      if (email != null && email.isNotEmpty) {
        final receivedInvites = await _firestore.collection('invites').where('toEmail', isEqualTo: email.toLowerCase().trim()).get();
        for (var doc in receivedInvites.docs) { batch.delete(doc.reference); }
      }
      
      await batch.commit();
      if (kDebugMode) print('SOCIAL: ✅ Invitations de $uid effacées.');
    } catch (e) {
      if (kDebugMode) print('SOCIAL: ⚠️ Erreur lors du nettoyage des invitations : $e');
    }
  }
}
