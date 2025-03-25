import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AuthProvider extends ChangeNotifier {
  User? _user;
  bool _isFirstTimeUser = false;

  User? get user => _user;
  bool get isFirstTimeUser => _isFirstTimeUser;

  AuthProvider() {
    _initializeAuthState();
  }

  void _initializeAuthState() {
    FirebaseAuth.instance.authStateChanges().listen((user) {
      _user = user;
      if (user != null) {
        _isFirstTimeUser = user.metadata.creationTime == user.metadata.lastSignInTime;
      }
      notifyListeners();
    });
  }

  Future<void> logout(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();
      _user = null;
      notifyListeners();
      Navigator.pushReplacementNamed(context, '/login');
    } catch (e) {
      print('Logout failed: $e');
    }
  }
}

final authProvider = ChangeNotifierProvider<AuthProvider>((ref) => AuthProvider());