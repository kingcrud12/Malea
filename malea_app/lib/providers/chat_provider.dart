import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/chat_service.dart';
import '../utils/moderation_utils.dart';
import '../models/chat_room_model.dart';
import '../models/message_model.dart';

class ModerationException implements Exception {
  final String message;
  ModerationException(this.message);
  @override
  String toString() => message;
}

class ChatProvider extends ChangeNotifier {
  final ChatService _chatService = ChatService();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  /// Send a message with Moderation
  Future<void> sendMessage({
    required String roomId,
    required String senderId,
    required String receiverId,
    required String senderName,
    required String text,
  }) async {
    // 1. Check Moderation (Async)
    if (!await ChatModerationService.validateMessage(text)) {
      throw ModerationException(
        "Votre message contient des mots grossiers ou des insultes et n'a pas pu être envoyé.",
      );
    }

    try {
      await _chatService.sendMessage(
        roomId: roomId,
        senderId: senderId,
        receiverId: receiverId,
        senderName: senderName,
        text: text,
      );
    } catch (e) {
      print("CHAT_ERROR: Error sending message: $e");
      rethrow; // Propagate to let UI handle the error
    }
  }

  /// Create and fetch chat room
  Future<String> getOrCreateChatRoom(String uid1, String uid2) async {
    final roomId = _chatService.getRoomId(uid1, uid2);
    await _chatService.createChatRoom(roomId, [uid1, uid2]);
    return roomId;
  }

  /// Streams
  Stream<List<MessageModel>> getMessages(String roomId) {
    return _chatService.getMessagesStream(roomId);
  }

  Stream<ChatRoomModel?> getRoom(String roomId) {
    return _chatService.getRoomStream(roomId);
  }

  Future<void> reportAndBlock(
    String roomId,
    String currentUid,
    String otherUid,
  ) async {
    _isLoading = true;
    notifyListeners();

    try {
      await _chatService.reportAndBlock(
        roomId: roomId,
        currentUid: currentUid,
        otherUid: otherUid,
      );
    } catch (e) {
      print("CHAT_ERROR: Error reporting user: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
