import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/social_service.dart';
import '../services/favorites_service.dart';

class AuthProvider with ChangeNotifier {
  final AuthService _authService = AuthService();
  UserModel? _user;
  bool _isLoading = true;

  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _user != null;
  bool get isGuest => FirebaseAuth.instance.currentUser?.isAnonymous ?? true;

  bool get isEligibleForPhoneInvite {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null || currentUser.isAnonymous) return false;

    // Check provider data for Apple, Google or Password
    final providers = currentUser.providerData
        .map((p) => p.providerId)
        .toList();

    // Exception for Apple: always eligible (requested for phone invitations)
    if (providers.contains('apple.com')) return true;

    // Standard logic for Google/Password: requires registered phone number
    if (_user == null ||
        _user!.phoneNumber == null ||
        _user!.phoneNumber!.isEmpty)
      return false;
    return providers.contains('google.com') || providers.contains('password');
  }

  AuthProvider() {
    _init();
  }

  // Initialize and listen to auth state changes
  void _init() {
    _authService.userStream.listen((User? firebaseUser) async {
      if (firebaseUser != null) {
        // 1. Immediate UI Feedback: use firebase user data first
        final names = (firebaseUser.displayName ?? "").split(" ");
        final String firstname = names.isNotEmpty ? names[0] : "Utilisateur";
        final String lastname = names.length > 1
            ? names.sublist(1).join(" ")
            : "";

        _user = UserModel(
          uid: firebaseUser.uid,
          email: firebaseUser.email ?? "",
          firstname: firstname,
          lastname: lastname,
          photoUrl: firebaseUser.photoURL,
        );
        _isLoading = false;
        notifyListeners();

        // 2. Secondary Sync: fetch full profile from Firestore
        final firestoreUser = await _authService.getUserData(firebaseUser.uid);
        if (firestoreUser != null) {
          _user = firestoreUser;
          notifyListeners();
        }

        // 3. Social Sync: Automatically check and link friends
        SocialService().checkPendingInvitations(
          firebaseUser.uid,
          firebaseUser.email ?? "",
          firstname,
        );
      } else {
        _user = null;
        _isLoading = false;
        notifyListeners();
      }
    });
  }

  // Wrappers for UI easy access
  Future<String?> signInWithGoogle() async {
    try {
      final result = await _authService.signInWithGoogle();
      return result != null ? null : "Échec de la connexion Google";
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> signInWithApple() async {
    try {
      final result = await _authService.signInWithApple();
      return result != null ? null : "Échec de la connexion";
    } catch (e) {
      if (e is FirebaseAuthException) {
        return "Erreur : ${e.message}";
      }
      return "Une erreur technique est survenue";
    }
  }

  Future<bool> register(
    String email,
    String password,
    String firstname,
    String lastname,
  ) async {
    final result = await _authService.registerWithEmailPassword(
      email: email,
      password: password,
      firstname: firstname,
      lastname: lastname,
    );
    if (result != null) {
      // Direct social check to ensure immediate friendship sealing
      SocialService().checkPendingInvitations(
        result.user!.uid,
        email,
        firstname,
      );
    }
    return result != null;
  }

  Future<bool> login(String email, String password) async {
    final result = await _authService.signInWithEmailPassword(email, password);
    return result != null;
  }

  Future<String?> resetPassword(String email) async {
    try {
      await _authService.sendPasswordResetEmail(email);
      return null;
    } catch (e) {
      if (e is FirebaseAuthException) {
        return e.message;
      }
      return "Une erreur est survenue lors de la réinitialisation";
    }
  }

  Future<void> loginAnonymously() async {
    await _authService.signInAnonymously();
  }

  Future<void> logout() async {
    await _authService.signOut();
  }

  Future<void> updateProfile({
    String? firstname,
    String? lastname,
    String? phoneNumber,
    String? gender,
    int? age,
    String? pseudo,
    String? photoUrl,
  }) async {
    if (_user == null) return;

    final Map<String, dynamic> data = {};
    if (firstname != null) data['firstname'] = firstname;
    if (lastname != null) data['lastname'] = lastname;
    if (phoneNumber != null) data['phoneNumber'] = phoneNumber;
    if (gender != null) data['gender'] = gender;
    if (age != null) data['age'] = age;
    if (photoUrl != null) data['photoUrl'] = photoUrl;

    // Pseudo update is handled separately because of uniqueness transaction
    bool pseudoChanged = false;
    if (pseudo != null && pseudo != _user!.pseudo) {
      await _authService.updatePseudo(_user!.uid, pseudo, _user!.pseudo);
      pseudoChanged = true;
    }

    if (data.isEmpty && !pseudoChanged) return;

    try {
      if (data.isNotEmpty) {
        await _authService.updateUserData(_user!.uid, data);
      }

      // Update local state
      _user = UserModel(
        uid: _user!.uid,
        email: _user!.email,
        firstname: firstname ?? _user!.firstname,
        lastname: lastname ?? _user!.lastname,
        photoUrl: photoUrl ?? _user!.photoUrl,
        phoneNumber: phoneNumber ?? _user!.phoneNumber,
        gender: gender ?? _user!.gender,
        age: age ?? _user!.age,
        pseudo: pseudo ?? _user!.pseudo,
      );
      notifyListeners();
    } catch (e) {
      print("Error updating profile: $e");
      rethrow;
    }
  }

  Future<void> updateProfileImage(File imageFile) async {
    if (_user == null) return;

    try {
      _isLoading = true;
      notifyListeners();

      final newUrl = await _authService.uploadProfileImage(
        _user!.uid,
        imageFile,
      );
      if (newUrl != null) {
        await updateProfile(
          photoUrl: newUrl,
        ); // Re-uses the general update logic
      }
    } catch (e) {
      print("Error updating profile image: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteAccount() async {
    if (_user == null) return;
    final uid = _user!.uid;
    final email = _user!.email;
    print('🛠️ Starting account deletion for uid=$uid email=$email');
    try {
      _isLoading = true;
      notifyListeners();

      // 1. Wipe social data (friends, notifications, invites)
      await SocialService().wipeUserData(uid, email);
      print('✅ Social data wiped');

      // 2. Wipe favorites
      await FavoriteService().deleteAllFavorites(uid);
      print('✅ Favorites wiped');

      // 3. Delete Firestore user document
      await _authService.deleteUserData(uid);
      print('✅ Firestore user document deleted');

      // 4. Attempt to delete Firebase Auth account
      final User? firebaseUser = FirebaseAuth.instance.currentUser;
      if (firebaseUser != null) {
        try {
          await firebaseUser.delete();
          print('✅ Firebase Auth account deleted');
        } on FirebaseAuthException catch (e) {
          if (e.code == 'requires-recent-login') {
            print('⚠️ Requires recent login – skipping Auth deletion');
          } else {
            rethrow;
          }
        }
      }

      // 5. Ensure logout then switch to guest (anonymous) mode
      await logout();
      print('🔒 Logged out');
      await loginAnonymously();
      print('👤 Switched to anonymous guest mode');

      _user = null;
      _isLoading = false;
      notifyListeners();
      print('✅ Account deletion flow completed');
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      print('❌ Error deleting account: $e');
      rethrow;
    }
  }
}
