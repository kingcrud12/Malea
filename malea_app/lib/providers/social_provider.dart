import 'dart:async';
import 'package:flutter/foundation.dart';
import '../services/social_service.dart';

class SocialProvider with ChangeNotifier {
  final SocialService _socialService = SocialService();
  int _unreadCount = 0;
  List<String> _friendUids = [];
  StreamSubscription? _countSubscription;
  StreamSubscription? _friendsSubscription;
  String? _currentUid;

  int get unreadCount => _unreadCount;
  List<String> get friendUids => _friendUids;

  bool isFriend(String uid) => _friendUids.contains(uid);

  /// Triggered by ProxyProvider in main.dart
  void updateUserId(String? uid) {
    if (_currentUid == uid) return;
    _currentUid = uid;
    _countSubscription?.cancel();
    _friendsSubscription?.cancel();

    if (uid != null) {
      _countSubscription = _socialService
          .getUnreadNotificationsCount(uid)
          .listen(
            (count) {
              _unreadCount = count;
              notifyListeners();
            },
            onError: (e) {
              if (kDebugMode)
                print('SOCIAL: ❌ Erreur stream unread notifications: $e');
            },
          );

      _friendsSubscription = _socialService
          .getFriendsStream(uid)
          .listen(
            (friends) {
              _friendUids = friends;
              notifyListeners();
            },
            onError: (e) {
              if (kDebugMode) print('SOCIAL: ❌ Erreur stream list amis: $e');
            },
          );
    } else {
      _unreadCount = 0;
      _friendUids = [];
      notifyListeners();
    }
  }

  Future<void> sendDirectFriendRequest(String fromName, String toUid) async {
    if (_currentUid == null) return;
    await _socialService.sendDirectFriendRequest(
      fromUid: _currentUid!,
      fromName: fromName,
      toUid: toUid,
    );
  }

  Future<void> inviteByPhoneNumber(String fromName, String phoneNumber) async {
    if (_currentUid == null) return;
    await _socialService.inviteByPhoneNumber(
      fromUid: _currentUid!,
      fromName: fromName,
      toPhoneNumber: phoneNumber,
    );
  }

  Future<void> inviteByEmail(String fromName, String email) async {
    if (_currentUid == null) return;
    await _socialService.inviteByEmail(
      fromUid: _currentUid!,
      fromName: fromName,
      toEmail: email,
    );
  }

  Future<void> inviteByPseudo(String fromName, String pseudo) async {
    if (_currentUid == null) return;
    await _socialService.inviteByPseudo(
      fromUid: _currentUid!,
      fromName: fromName,
      toPseudo: pseudo,
    );
  }

  Future<void> sendInvite(String fromUid, String fromName, String email) async {
    await _socialService.sendInvitation(fromUid, fromName, email);
  }

  Future<void> markNotificationsAsRead() async {
    if (_currentUid == null) return;
    await _socialService.markAllAsRead(_currentUid!);
  }

  @override
  void dispose() {
    _countSubscription?.cancel();
    super.dispose();
  }
}
