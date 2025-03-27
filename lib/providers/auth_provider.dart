import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/token_storage.dart';

class User {
  final String id;
  final String name;
  final String email;
  final String role;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });
}

class AuthState {
  final User? user;
  final bool isLoading;
  final String? error;
  final bool isAuthenticated;

  AuthState({
    this.user,
    this.isLoading = false,
    this.error,
    this.isAuthenticated = false,
  });

  AuthState copyWith({
    User? user,
    bool? isLoading,
    String? error,
    bool? isAuthenticated,
  }) {
    return AuthState(
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(AuthState()) {
    _initializeAuthState();
  }

  Future<void> _initializeAuthState() async {
    state = state.copyWith(isLoading: true);
    
    try {
      final token = await TokenStorage.getToken();
      if (token != null) {
        await _validateToken(token);
      } else {
        state = state.copyWith(isAuthenticated: false, isLoading: false);
      }
    } catch (e) {
      state = state.copyWith(
        error: 'Failed to initialize authentication state',
        isLoading: false,
        isAuthenticated: false,
      );
    }
  }

  Future<bool> _validateToken(String token) async {
    try {
      // Make an API call to validate the token
      final response = await http.get(
        Uri.parse('http://localhost:5000/api/users/profile'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final userData = json.decode(response.body);
        
        final user = User(
          id: userData['_id'],
          name: userData['name'],
          email: userData['email'],
          role: userData['role'] ?? 'user',
        );
        
        state = state.copyWith(
          user: user,
          isAuthenticated: true,
          isLoading: false,
          error: null,
        );
        return true;
      } else {
        // Token is invalid, remove it
        await TokenStorage.deleteToken();
        state = state.copyWith(
          user: null,
          isAuthenticated: false,
          isLoading: false,
        );
        return false;
      }
    } catch (e) {
      state = state.copyWith(
        isAuthenticated: false,
        isLoading: false,
        error: 'Failed to validate authentication token',
      );
      return false;
    }
  }

  void setUser(String id, String name, String email, String role) {
    final user = User(
      id: id,
      name: name,
      email: email,
      role: role,
    );
    
    state = state.copyWith(
      user: user,
      isAuthenticated: true,
      isLoading: false,
      error: null,
    );
  }

  Future<void> login(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await http.post(
        Uri.parse('http://localhost:5000/api/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'email': email, 'password': password}),
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final token = data['token'];
        
        // Save token to shared preferences
        await TokenStorage.saveToken(token);
        
        // Set user data
        setUser(
          data['_id'], 
          data['name'], 
          data['email'], 
          data['role'] ?? 'user'
        );
      } else {
        final errorData = json.decode(response.body);
        state = state.copyWith(
          error: errorData['message'] ?? 'Login failed',
          isLoading: false,
          isAuthenticated: false,
        );
      }
    } catch (e) {
      state = state.copyWith(
        error: 'Network error. Please check your connection.',
        isLoading: false,
        isAuthenticated: false,
      );
    }
  }

  Future<void> logout() async {
    state = state.copyWith(isLoading: true);
    
    try {
      await TokenStorage.deleteToken();
      
      state = state.copyWith(
        user: null,
        isAuthenticated: false,
        isLoading: false,
        error: null,
      );
    } catch (e) {
      state = state.copyWith(
        error: 'Failed to logout',
        isLoading: false,
      );
    }
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) => AuthNotifier());