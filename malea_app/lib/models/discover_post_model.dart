import 'package:cloud_firestore/cloud_firestore.dart';

class DiscoverPostModel {
  final String id;
  final String userId;
  final String userName;
  final String? userAvatar;
  final String spotName;
  final String address;
  final String review;
  final double rating;
  final List<String> imageUrls; // New field for photos
  final String status; // 'pending' or 'confirmed'
  final DateTime timestamp;

  DiscoverPostModel({
    required this.id,
    required this.userId,
    required this.userName,
    this.userAvatar,
    required this.spotName,
    required this.address,
    required this.review,
    required this.rating,
    this.imageUrls = const [],
    required this.status,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'userAvatar': userAvatar,
      'spotName': spotName,
      'address': address,
      'review': review,
      'rating': rating,
      'imageUrls': imageUrls,
      'status': status,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }

  factory DiscoverPostModel.fromMap(Map<String, dynamic> map, String docId) {
    return DiscoverPostModel(
      id: docId,
      userId: map['userId'] ?? '',
      userName: map['userName'] ?? '',
      userAvatar: map['userAvatar'],
      spotName: map['spotName'] ?? '',
      address: map['address'] ?? '',
      review: map['review'] ?? '',
      rating: (map['rating'] ?? 0.0).toDouble(),
      imageUrls: List<String>.from(map['imageUrls'] ?? []),
      status: map['status'] ?? 'pending',
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
