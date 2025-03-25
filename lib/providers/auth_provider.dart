import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user.dart'; // Import the User model

class AuthProvider extends ChangeNotifier {
  User? _user;
  bool _isFirstTimeUser = false;

  User? get user => _user;
  bool get isFirstTimeUser => _isFirstTimeUser;

  AuthProvider() {
    _initializeAuthState();
  }

  void _initializeAuthState() {
    // Logic to initialize auth state can be added here
  }

  Future<void> logout(BuildContext context) async {
    try {
      _user = null;
      notifyListeners();
      Navigator.pushReplacementNamed(context, '/login');
    } catch (e) {
      print('Logout failed: $e');
    }
  }
}

final authProvider = ChangeNotifierProvider<AuthProvider>((ref) => AuthProvider());