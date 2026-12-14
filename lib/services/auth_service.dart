import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? _user;
  bool _isLoading = false;

  User? get currentUser => _user;
  bool get isLoading => _isLoading;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // ============= CONSTRUCTOR===============
  AuthService() {
    print('🔥 AuthService initialized');
    _auth.authStateChanges().listen((User? user) {
      print('🔄 Auth state changed: ${user?.uid ?? 'NULL'}');
      _user = user;
      _isLoading = false;
      notifyListeners();
    });
  }

  // =============== REGISTER WITH EMAIL - SAVE TO FIRESTORE====================
  Future<void> registerWithEmail(
      String email,
      String password,
      String name,
      String role,
      ) async {
    _isLoading = true;
    notifyListeners();

    try {
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);

      // SAVE TO FIRESTORE - collection "users"
      await _firestore.collection('users').doc(userCredential.user!.uid).set({
        'uid': userCredential.user!.uid,
        'name': name,
        'email': email,
        'role': role,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await userCredential.user?.updateDisplayName(name);


    } catch (e) {
      _isLoading = false;
      notifyListeners();
      throw Exception(e.toString());
    }
  }

  // ================SIGN IN WITH EMAIL===================
  Future<void> signInWithEmail(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      throw Exception(e.toString());
    }
  }

  // ================GET AUTH ERROR MESSAGE==================

  String _getAuthErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No user found with this email';
      case 'wrong-password':
        return 'Incorrect password';
      case 'invalid-email':
        return 'Invalid email format';
      case 'user-disabled':
        return 'This account has been disabled';
      case 'too-many-requests':
        return 'Too many attempts. Try again later';
      case 'network-request-failed':
        return 'Network error. Check your connection';
      default:
        return 'Login failed. Please try again';
    }
  }

  // ==============LOGOUT=================
  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _auth.signOut();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      throw Exception(e.toString());
    }
  }

  // =============GET USER ROLE - FROM "users" collection====================
  Future<String> getUserRole(String uid) async {
    try {
      print('🔍 Checking role for UID: $uid');
      DocumentSnapshot doc = await _firestore.collection('users').doc(uid).get();

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        final role = data['role'] ?? 'student';
        print('✅ Role found: $role');
        return role;
      } else {
        print('❌ User document not found in Firestore');
        return 'student';
      }
    } catch (e) {
      print('❌ Error getting role: $e');
      return 'student';
    }
  }

  // =============GET USER NAME=============
  Future<String> getUserName(String uid) async {
    try {
      DocumentSnapshot doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        return doc.get('name') ?? 'User';
      }
      return 'User';
    } catch (e) {
      return 'User';
    }
  }

  // =============ET USER DATA==============
  Future<Map<String, dynamic>?> getUserData(String uid) async {
    try {
      DocumentSnapshot doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        return doc.data() as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // ============UPDATE USER NAME===============
  Future<void> updateUserName(String uid, String newName) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'name': newName,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await _auth.currentUser?.updateDisplayName(newName);
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  // =============RESET PASSWORD=================
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  // ============IS EMAIL VERIFIED==================
  bool get isEmailVerified => _auth.currentUser?.emailVerified ?? false;
}