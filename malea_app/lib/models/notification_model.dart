import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final String id;
  final String toUid;
  final String? fromUid;
  final String? fromName;
  final String message;
  final String type;
  final bool read;
  final DateTime createdAt;
  final String? inviteId;
  final String? placeId;

  NotificationModel({
    required this.id,
    required this.toUid,
    this.fromUid,
    this.fromName,
    required this.message,
    required this.type,
    required this.read,
    required this.createdAt,
    this.inviteId,
    this.placeId,
  });

  /// Factory to create a NotificationModel from a Firestore document
  factory NotificationModel.fromMap(Map<String, dynamic> map, String documentId) {
    return NotificationModel(
      id: documentId,
      toUid: map['toUid'] ?? '',
      fromUid: map['fromUid'],
      fromName: map['fromName'],
      message: map['message'] ?? '',
      type: map['type'] ?? '',
      read: map['read'] ?? false,
      // Firestore returns a Timestamp, we convert it to Dart DateTime
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      inviteId: map['inviteId'],
      placeId: map['placeId'],
    );
  }

  /// Converts the model to a Map for Firestore storage
  Map<String, dynamic> toMap() {
    return {
      'toUid': toUid,
      'fromUid': fromUid,
      'fromName': fromName,
      'message': message,
      'type': type,
      'read': read,
      'createdAt': Timestamp.fromDate(createdAt),
      'inviteId': inviteId,
      'placeId': placeId,
    };
  }
}
