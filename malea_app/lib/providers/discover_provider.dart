import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/discover_post_model.dart';
import '../models/comment_model.dart';
import '../services/discover_service.dart';
import '../services/notification_service.dart';
import '../models/notification_model.dart';

class DiscoverProvider with ChangeNotifier {
  final DiscoverService _service = DiscoverService();
  final NotificationService _notificationService = NotificationService();

  List<DiscoverPostModel> _posts = [];
  bool _isLoading = false;
  String? _error;
  StreamSubscription? _subscription;

  // Approval Listener
  StreamSubscription? _approvalSubscription;
  String? _userId;
  final Map<String, String> _postStatusCache =
      {}; // Cache to track status changes

  List<DiscoverPostModel> get posts => _posts;
  bool get isLoading => _isLoading;
  String? get error => _error;

  DiscoverProvider() {
    _startListening();
  }

  void updateUserId(String? userId) {
    if (_userId == userId) return;
    final bool wasGuest = _userId == null;
    _userId = userId;

    // If we transition from guest to user, or user changes, restart global listener to refresh permissions/state
    if (wasGuest && userId != null) {
      _startListening();
    }

    _startApprovalListener();
  }

  void _startListening() {
    _subscription?.cancel(); // Cancel previous if exists
    _isLoading = true;
    _error = null;
    _posts = []; // Clear current posts to avoid flicker of old data

    _subscription = _service.getConfirmedPostsStream().listen(
      (updatedPosts) {
        if (_posts.length != updatedPosts.length ||
            _posts.firstOrNull?.id != updatedPosts.firstOrNull?.id) {
          _posts = updatedPosts;
          _isLoading = false;
          _error = null;
          notifyListeners();
        } else {
          _isLoading = false;
          _error = null;
          notifyListeners();
        }
      },
      onError: (e) {
        print('Firestore Discover error: $e');
        _error = e.toString();
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  void _startApprovalListener() {
    _approvalSubscription?.cancel();
    _postStatusCache.clear();

    if (_userId == null) return;

    _approvalSubscription = _service.getUserPostsStream(_userId!).listen((
      userPosts,
    ) {
      for (var post in userPosts) {
        final oldStatus = _postStatusCache[post.id];

        // If it was pending and now confirmed, trigger notification
        if (oldStatus == 'pending' && post.status == 'confirmed') {
          // 1. Local Notification
          _notificationService.showNotification(
            title: 'Bonne nouvelle ! 🌟',
            body:
                'Votre publication pour "${post.spotName}" a été approuvée et est maintenant en ligne !',
          );

          // 2. In-App Notification (Firestore)
          final newNotif = NotificationModel(
            id: '', // Firestore will generate an ID
            toUid: _userId!,
            message: 'Votre publication pour "${post.spotName}" a été approuvée ! ✨',
            type: 'post_approved',
            read: false,
            createdAt: DateTime.now(),
          );
          
          FirebaseFirestore.instance
              .collection('notifications')
              .add(newNotif.toMap());
        }

        // Update cache
        _postStatusCache[post.id] = post.status;
      }
    });
  }

  Future<void> createPost(DiscoverPostModel post, List<File> images) async {
    try {
      List<String> imageUrls = [];
      if (images.isNotEmpty) {
        imageUrls = await _service.uploadImages(post.userId, images);
      }

      final postWithImages = DiscoverPostModel(
        id: post.id,
        userId: post.userId,
        userName: post.userName,
        userAvatar: post.userAvatar,
        spotName: post.spotName,
        address: post.address,
        review: post.review,
        rating: post.rating,
        imageUrls: imageUrls,
        status: post.status,
        timestamp: post.timestamp,
      );

      await _service.createPost(postWithImages);
    } catch (e) {
      print('Error creating post: $e');
      rethrow;
    }
  }

  Future<void> addComment(String postId, CommentModel comment) async {
    try {
      await _service.addComment(postId, comment);
    } catch (e) {
      print('Error adding comment: $e');
      rethrow;
    }
  }

  Stream<List<CommentModel>> getCommentsStream(String postId) {
    return _service.getCommentsStream(postId);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _approvalSubscription?.cancel();
    super.dispose();
  }
}
