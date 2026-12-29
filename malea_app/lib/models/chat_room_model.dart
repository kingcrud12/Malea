import 'package:cloud_firestore/cloud_firestore.dart';

class ChatRoomModel {
  final String id;
  final List<String> uids;
  final bool isBlocked;
  final String lastMessage;
  final DateTime lastTimestamp;

  ChatRoomModel({
    required this.id,
    required this.uids,
    required this.isBlocked,
    required this.lastMessage,
    required this.lastTimestamp,
  });

  factory ChatRoomModel.fromMap(Map<String, dynamic> map, String documentId) {
    return ChatRoomModel(
      id: documentId,
      uids: List<String>.from(map['uids'] ?? []),
      isBlocked: map['isBlocked'] ?? false,
      lastMessage: map['lastMessage'] ?? '',
      lastTimestamp: (map['lastTimestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uids': uids,
      'isBlocked': isBlocked,
      'lastMessage': lastMessage,
      'lastTimestamp': Timestamp.fromDate(lastTimestamp),
    };
  }
}
