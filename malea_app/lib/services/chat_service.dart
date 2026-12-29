import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'social_service.dart';
import '../utils/encryption_utils.dart';
import '../models/chat_room_model.dart';
import '../models/message_model.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Generates a unique, deterministic room ID for two UIDs.
  String getRoomId(String uid1, String uid2) {
    List<String> ids = [uid1, uid2];
    ids.sort(); // Ensure room ID is always the same for the same two users
    return 'room_${ids[0]}_${ids[1]}';
  }

  /// Create or fetch a chat room
  Future<void> createChatRoom(String roomId, List<String> uids) async {
    final doc = await _firestore.collection('chat_rooms').doc(roomId).get();
    if (!doc.exists) {
      await _firestore.collection('chat_rooms').doc(roomId).set({
        'uids': uids,
        'isBlocked': false,
        'lastMessage': '',
        'lastTimestamp': FieldValue.serverTimestamp(),
      });
    }
  }

  /// Listen to messages in a room
  Stream<List<MessageModel>> getMessagesStream(String roomId) {
    return _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => MessageModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  /// Send a message with Encryption and Notifications
  Future<void> sendMessage({
    required String roomId,
    required String senderId,
    required String receiverId,
    required String senderName,
    required String text,
  }) async {
    if (text.trim().isEmpty) return;

    // 1. Encrypt the text before sending
    final encryptedText = EncryptionService.encrypt(text.trim());

    final batch = _firestore.batch();

    // 2. Add message to sub-collection
    final messageRef = _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .doc();

    batch.set(messageRef, {
      'senderId': senderId,
      'text': encryptedText,
      'timestamp': FieldValue.serverTimestamp(),
    });

    // 3. Update room metadata for listing (Encrypted)
    batch.update(_firestore.collection('chat_rooms').doc(roomId), {
      'lastMessage': encryptedText,
      'lastTimestamp': FieldValue.serverTimestamp(),
    });

    // 4. Create an in-app notification for the recipient
    final notifRef = _firestore.collection('notifications').doc();
    batch.set(notifRef, {
      'toUid': receiverId,
      'fromUid': senderId,
      'fromName': senderName,
      'message': 'Nouveau message de $senderName 💬',
      'type': 'chat_message',
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  /// Report and block logic
  Future<void> reportAndBlock({
    required String roomId,
    required String currentUid,
    required String otherUid,
  }) async {
    try {
      // 1. Block the chat room
      await _firestore.collection('chat_rooms').doc(roomId).update({
        'isBlocked': true,
      });

      // 2. Remove from friends list
      await SocialService().deleteFriend(currentUid, otherUid);

      if (kDebugMode) {
        print(
          'CHAT: Room $roomId blocked and friendship removed between $currentUid and $otherUid',
        );
      }
    } catch (e) {
      if (kDebugMode) print('CHAT_ERROR: Error during report/block: $e');
    }
  }

  /// Check if room is blocked
  Stream<ChatRoomModel?> getRoomStream(String roomId) {
    return _firestore.collection('chat_rooms').doc(roomId).snapshots().map(
        (doc) => doc.exists ? ChatRoomModel.fromMap(doc.data()!, doc.id) : null);
  }
}
