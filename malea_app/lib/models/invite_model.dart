import 'package:cloud_firestore/cloud_firestore.dart';

class InviteModel {
  final String id;
  final String fromUid;
  final String fromName;
  final String toEmail;
  final String status;
  final DateTime createdAt;

  InviteModel({
    required this.id,
    required this.fromUid,
    required this.fromName,
    required this.toEmail,
    required this.status,
    required this.createdAt,
  });

  factory InviteModel.fromMap(Map<String, dynamic> map, String documentId) {
    return InviteModel(
      id: documentId,
      fromUid: map['fromUid'] ?? '',
      fromName: map['fromName'] ?? '',
      toEmail: map['toEmail'] ?? '',
      status: map['status'] ?? 'pending',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fromUid': fromUid,
      'fromName': fromName,
      'toEmail': toEmail,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
