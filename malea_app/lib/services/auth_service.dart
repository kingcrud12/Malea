import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'dart:math';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  Stream<User?> get userStream => _auth.authStateChanges();

  Future<UserCredential?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential = await _auth.signInWithCredential(
        credential,
      );
      final User? firebaseUser = userCredential.user;

      if (firebaseUser != null) {
        final doc = await _firestore
            .collection('users')
            .doc(firebaseUser.uid)
            .get();

        if (!doc.exists) {
          final List<String> names = (googleUser.displayName ?? "").split(" ");
          final String firstname = names.isNotEmpty ? names[0] : "Utilisateur";
          final String lastname = names.length > 1
              ? names.sublist(1).join(" ")
              : "";

          await _saveUserToFirestore(
            uid: firebaseUser.uid,
            email: firebaseUser.email ?? googleUser.email,
            firstname: firstname,
            lastname: lastname,
            photoUrl: firebaseUser.photoURL ?? googleUser.photoUrl,
          );
        }
      }

      return userCredential;
    } catch (e) {
      print("Google Sign-In Error: $e");
      return null;
    }
  }

  Future<UserCredential?> signInWithApple() async {
    AuthorizationCredentialAppleID? appleCredential;
    try {
      final rawNonce = _generateNonce();
      final String hashedNonce = _sha256ofString(rawNonce);

      appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: hashedNonce,
      );

      final AuthCredential credential = AppleAuthProvider.credentialWithIDToken(
        appleCredential.identityToken!,
        rawNonce,
        AppleFullPersonName(
          givenName: appleCredential.givenName,
          familyName: appleCredential.familyName,
        ),
      );

      final UserCredential userCredential = await _auth.signInWithCredential(
        credential,
      );
      final User? firebaseUser = userCredential.user;

      if (firebaseUser != null) {
        final doc = await _firestore
            .collection('users')
            .doc(firebaseUser.uid)
            .get();
        if (!doc.exists) {
          final String firstname = appleCredential.givenName ?? "Utilisateur";
          final String lastname = appleCredential.familyName ?? "";

          await _saveUserToFirestore(
            uid: firebaseUser.uid,
            email: firebaseUser.email ?? appleCredential.email ?? "",
            firstname: firstname,
            lastname: lastname,
            photoUrl: firebaseUser.photoURL,
          );
        }

        if (appleCredential.givenName != null ||
            appleCredential.familyName != null) {
          final displayName =
              "${appleCredential.givenName ?? ''} ${appleCredential.familyName ?? ''}"
                  .trim();
          if (displayName.isNotEmpty) {
            await firebaseUser.updateDisplayName(displayName);
          }
        }
      }

      return userCredential;
    } on FirebaseAuthException {
      rethrow;
    } catch (e) {
      print("Error during Apple Sign-In: $e");
      rethrow;
    }
  }

  String _generateNonce([int length = 32]) {
    const charset =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(
      length,
      (_) => charset[random.nextInt(charset.length)],
    ).join();
  }

  String _sha256ofString(String input) {
    final bytes = utf8.encode(input);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<UserCredential?> registerWithEmailPassword({
    required String email,
    required String password,
    required String firstname,
    required String lastname,
  }) async {
    try {
      final UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);

      await _saveUserToFirestore(
        uid: userCredential.user!.uid,
        email: email,
        firstname: firstname,
        lastname: lastname,
      );

      return userCredential;
    } catch (e) {
      print("Registration Error: $e");
      return null;
    }
  }

  Future<UserCredential?> signInWithEmailPassword(
    String email,
    String password,
  ) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      print("Login Error: $e");
      return null;
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  Future<UserCredential?> signInAnonymously() async {
    try {
      return await _auth.signInAnonymously();
    } catch (e) {
      print("Anonymous Sign-In Error: $e");
      return null;
    }
  }

  Future<void> _saveUserToFirestore({
    required String uid,
    required String email,
    required String firstname,
    required String lastname,
    String? photoUrl,
  }) async {
    final Map<String, dynamic> userData = {
      'uid': uid,
      'email': email,
      'firstname': firstname,
      'lastname': lastname,
    };
    if (photoUrl != null) userData['photoUrl'] = photoUrl;

    await _firestore
        .collection('users')
        .doc(uid)
        .set(userData, SetOptions(merge: true));
  }

  Future<void> updateUserData(String uid, Map<String, dynamic> data) async {
    await _firestore
        .collection('users')
        .doc(uid)
        .set(data, SetOptions(merge: true));
  }

  Future<bool> checkPseudoAvailable(String pseudo) async {
    final doc = await _firestore
        .collection('pseudos')
        .doc(pseudo.toLowerCase().trim())
        .get();
    return !doc.exists;
  }

  Future<void> updatePseudo(
    String uid,
    String newPseudo,
    String? oldPseudo,
  ) async {
    final newPseudoLower = newPseudo.toLowerCase().trim();
    final oldPseudoLower = oldPseudo?.toLowerCase().trim();

    if (newPseudoLower == oldPseudoLower) return;

    return _firestore.runTransaction((transaction) async {
      final newPseudoDoc = await transaction.get(
        _firestore.collection('pseudos').doc(newPseudoLower),
      );
      if (newPseudoDoc.exists) {
        throw Exception('Ce pseudo est déjà utilisé.');
      }

      if (oldPseudoLower != null && oldPseudoLower.isNotEmpty) {
        transaction.delete(
          _firestore.collection('pseudos').doc(oldPseudoLower),
        );
      }

      transaction.set(_firestore.collection('pseudos').doc(newPseudoLower), {
        'uid': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      transaction.update(_firestore.collection('users').doc(uid), {
        'pseudo': newPseudo,
      });
    });
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  Future<UserModel?> getUserData(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return UserModel.fromMap(doc.data()!);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<void> deleteUserData(String uid) async {
    await _firestore.collection('users').doc(uid).delete();
  }

  Future<String?> uploadProfileImage(String uid, File imageFile) async {
    try {
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('users')
          .child('thumbnails')
          .child('$uid.jpg');

      final uploadTask = await storageRef.putFile(imageFile);
      final downloadUrl = await uploadTask.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      print("Error uploading profile image: $e");
      return null;
    }
  }
}
