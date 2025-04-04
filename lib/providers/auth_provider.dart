import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/user.dart';
import '../utils/token_storage.dart';
import 'package:logger/logger.dart';
import '../constants/config.dart';

final logger = Logger();

class AuthState {
  final bool isLoading;
  final User? user;
  final String? error;
  final bool isAuthenticated;

  AuthState({
    this.isLoading = false,
    this.user,
    this.error,
    this.isAuthenticated = false,
  });
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(AuthState()) {
    // Initialize authentication state
    _initAuth();
  }

  Future<void> _initAuth() async {
    state = AuthState(isLoading: true);
    try {
      final token = await TokenStorage.getToken();
      if (token != null) {
        // Verify token and get user data
        final userData = await _getUserData(token);
        if (userData != null) {
          state = AuthState(
            isAuthenticated: true,
            user: User(
              id: userData['_id'] ?? userData['id'],
              name: userData['name'],
              email: userData['email'],
              displayName: userData['name'],
              role: userData['role'] ?? 'buyer',
            ),
          );
          return;
        }
      }
      state = AuthState();
    } catch (e) {
      logger.e('Auth initialization error: $e');
      state = AuthState(error: 'Failed to initialize authentication');
    }
  }

  Future<Map<String, dynamic>?> _getUserData(String token) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.authUrl}/me'),
        headers: {
          'Authorization': 'Bearer $token'
        },
      );
      
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      return null;
    } catch (e) {
      logger.e('Error getting user data: $e');
      return null;
    }
  }

  Future<void> login(String email, String password) async {
    state = AuthState(isLoading: true);
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.authUrl}/login'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'email': email,
          'password': password,
        }),
      );
      
      logger.d('Login response status: ${response.statusCode}');
      logger.d('Login response body: ${response.body}');
      
      final data = json.decode(response.body);
      
      if (response.statusCode == 200) {
        // Save token - use accessToken instead of token
        await TokenStorage.saveToken(data['accessToken']);
        
        // Save refresh token if available
        if (data['refreshToken'] != null) {
          await TokenStorage.saveRefreshToken(data['refreshToken']);
        }
        
        // Set user state
        setUser(
          data['_id'], 
          data['name'], 
          data['email'], 
          data['role'] ?? 'buyer'
        );
      } else {
        state = AuthState(error: data['message'] ?? 'Login failed');
      }
    } catch (e) {
      logger.e('Login error: $e');
      state = AuthState(error: 'Network error. Please check your connection.');
    }
  }
  
  void setUser(String id, String name, String email, String role) {
    state = AuthState(
      isAuthenticated: true,
      user: User(
        id: id,
        name: name,
        email: email,
        displayName: name,
        role: role,
      ),
    );
  }
  
  Future<void> logout() async {
    await TokenStorage.deleteToken();
    state = AuthState();
  }
  
  Future<void> updateProfile({required String name, required String email}) async {
    if (state.user == null) {
      state = AuthState(error: 'Not authenticated');
      return;
    }
    
    state = AuthState(isLoading: true, isAuthenticated: true, user: state.user);
    
    try {
      final token = await TokenStorage.getToken();
      final response = await http.patch(
        Uri.parse('${ApiConfig.authUrl}/users/${state.user!.id}'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
        body: json.encode({
          'name': name,
          'email': email,
        }),
      );
      
      final data = json.decode(response.body);
      
      if (response.statusCode == 200) {
        setUser(
          state.user!.id,
          name,
          email,
          state.user!.role,
        );
      } else {
        state = AuthState(
          error: data['message'] ?? 'Failed to update profile',
          isAuthenticated: true,
          user: state.user,
        );
      }
    } catch (e) {
      logger.e('Update profile error: $e');
      state = AuthState(
        error: 'Network error. Please check your connection.',
        isAuthenticated: true,
        user: state.user,
      );
    }
  }
  
  // Admin-only methods
  Future<List<User>> getAllUsers() async {
    if (state.user == null || !state.user!.isAdmin) {
      throw Exception('Unauthorized access');
    }
    
    try {
      final token = await TokenStorage.getToken();
      final response = await http.get(
        Uri.parse('${ApiConfig.authUrl}/users'),
        headers: {
          'Authorization': 'Bearer $token'
        },
      );
      
      if (response.statusCode == 200) {
        final List<dynamic> usersData = json.decode(response.body);
        return usersData.map((userData) => User.fromJson(userData)).toList();
      } else {
        throw Exception('Failed to fetch users');
      }
    } catch (e) {
      logger.e('Get all users error: $e');
      throw Exception('Error fetching users: $e');
    }
  }
  
  Future<void> updateUserRole(String userId, String role) async {
    if (state.user == null || !state.user!.isAdmin) {
      throw Exception('Unauthorized access');
    }
    
    try {
      final token = await TokenStorage.getToken();
      final response = await http.patch(
        Uri.parse('${ApiConfig.authUrl}/users/$userId/role'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
        body: json.encode({'role': role}),
      );
      
      if (response.statusCode != 200) {
        final data = json.decode(response.body);
        throw Exception(data['message'] ?? 'Failed to update user role');
      }
    } catch (e) {
      logger.e('Update user role error: $e');
      throw Exception('Error updating user role: $e');
    }
  }
  
  Future<void> deleteUser(String userId) async {
    if (state.user == null || !state.user!.isAdmin) {
      throw Exception('Unauthorized access');
    }
    
    try {
      final token = await TokenStorage.getToken();
      final response = await http.delete(
        Uri.parse('${ApiConfig.authUrl}/users/$userId'),
        headers: {
          'Authorization': 'Bearer $token'
        },
      );
      
      if (response.statusCode != 200) {
        final data = json.decode(response.body);
        throw Exception(data['message'] ?? 'Failed to delete user');
      }
    } catch (e) {
      logger.e('Delete user error: $e');
      throw Exception('Error deleting user: $e');
    }
  }
}