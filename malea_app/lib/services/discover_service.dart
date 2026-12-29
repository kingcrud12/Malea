import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/discover_post_model.dart';
import '../models/comment_model.dart';

class DiscoverService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final String _collection = 'discover_posts';

  /// Upload multiple files to Firebase Storage and return their download URLs.
  /// Files are stored under posts/{uid}/... so Storage rules can restrict
  /// writes to the owner of the post.
  Future<List<String>> uploadImages(String uid, List<File> files) async {
    List<String> urls = [];
    for (var file in files) {
      String fileName = 'posts/$uid/${DateTime.now().millisecondsSinceEpoch}_${file.path.split('/').last}';
      TaskSnapshot snapshot = await _storage.ref().child(fileName).putFile(file);
      String url = await snapshot.ref.getDownloadURL();
      urls.add(url);
    }
    return urls;
  }

  /// Create a new post with 'pending' status and images
  Future<void> createPost(DiscoverPostModel post) async {
    await _firestore.collection(_collection).add(post.toMap());
  }

  /// Add a comment to a specific post
  Future<void> addComment(String postId, CommentModel comment) async {
    await _firestore
        .collection(_collection)
        .doc(postId)
        .collection('comments')
        .add(comment.toMap());
  }

  /// Get stream of comments for a specific post, ordered by timestamp
  Stream<List<CommentModel>> getCommentsStream(String postId) {
    return _firestore
        .collection(_collection)
        .doc(postId)
        .collection('comments')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return CommentModel.fromMap(doc.data(), doc.id);
      }).toList();
    });
  }

  /// Get stream of confirmed posts, ordered by timestamp
  Stream<List<DiscoverPostModel>> getConfirmedPostsStream() {
    return _firestore
        .collection(_collection)
        .where('status', isEqualTo: 'confirmed')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return DiscoverPostModel.fromMap(doc.data(), doc.id);
      }).toList();
    });
  }

  /// Get stream of all posts for a specific user (including pending)
  Stream<List<DiscoverPostModel>> getUserPostsStream(String userId) {
    return _firestore
        .collection(_collection)
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return DiscoverPostModel.fromMap(doc.data(), doc.id);
      }).toList();
    });
  }
}
