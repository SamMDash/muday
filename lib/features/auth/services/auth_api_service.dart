import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zemen/app/config/config.dart';
import 'package:zemen/core/services/http/default_http_client.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';
import 'package:zemen/features/profile/data/models/user.dart';

class BackendAuthSession {
  final String accessToken;
  final String? refreshToken;
  final User user;

  const BackendAuthSession({
    required this.accessToken,
    required this.user,
    this.refreshToken,
  });
}

class AuthApiService {
  AuthApiService({DefaultHttpClient? httpClient})
    : _httpClient = httpClient ?? DefaultHttpClient.instance;

  final DefaultHttpClient _httpClient;
  final String _baseUrl = ApiConfig.authUrl;

  Future<BackendAuthSession> login({
    required String email,
    required String password,
  }) async {
    final response = await _httpClient.post(
      '$_baseUrl/login',
      data: {'email': email, 'password': password},
    );
    return _sessionFromResponse(response.data);
  }

  Future<BackendAuthSession> register({
    required String name,
    required String email,
    required String password,
    required String role,
    String? businessCategory,
  }) async {
    final payload = <String, dynamic>{
      'name': name,
      'email': email,
      'password': password,
      'role': role,
    };
    if (businessCategory != null) {
      payload['businessCategory'] = businessCategory;
    }

    final response = await _httpClient.post('$_baseUrl/register', data: payload);
    return _sessionFromResponse(response.data);
  }

  Future<BackendAuthSession> registerSeller({
    required String name,
    required String email,
    required String password,
    required Map<String, dynamic> sellerProfile,
    List<XFile>? businessImages,
  }) async {
    final formData = FormData();
    formData.fields.addAll([
      MapEntry('name', name),
      MapEntry('email', email),
      MapEntry('password', password),
      const MapEntry('role', 'seller'),
      MapEntry('sellerProfile', json.encode(sellerProfile)),
    ]);

    if (businessImages != null) {
      for (var i = 0; i < businessImages.length; i++) {
        final image = businessImages[i];
        final bytes = await image.readAsBytes();
        final fileName = image.name.isNotEmpty ? image.name : 'business_$i.jpg';
        formData.files.add(
          MapEntry(
            'businessImages',
            MultipartFile.fromBytes(bytes, filename: fileName),
          ),
        );
      }
    }

    final response = await _httpClient.post(
      '$_baseUrl/register',
      data: formData,
      options: Options(headers: {'Content-Type': 'multipart/form-data'}),
    );

    return _sessionFromResponse(response.data);
  }

  Future<BackendAuthSession> exchangeSocialToken({
    required String idToken,
    required String provider,
    required String email,
    required String name,
    String? photoUrl,
  }) async {
    final response = await _httpClient.post(
      '$_baseUrl/social-login',
      data: {
        'idToken': idToken,
        'provider': provider,
        'email': email,
        'name': name,
        'photoUrl': photoUrl,
      },
    );

    final data = response.data as Map<String, dynamic>;
    final userData =
        (data['user'] as Map<String, dynamic>?) ?? Map<String, dynamic>.from(data);

    return BackendAuthSession(
      accessToken: (data['accessToken'] ?? data['token'] ?? '').toString(),
      refreshToken: data['refreshToken']?.toString(),
      user: User.fromJson(userData),
    );
  }

  Future<Map<String, dynamic>?> refreshToken(String refreshToken) async {
    final response = await _httpClient.post(
      '$_baseUrl/refresh',
      data: {'refreshToken': refreshToken},
    );

    if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
      return response.data as Map<String, dynamic>;
    }
    return null;
  }

  Future<void> logout(String? refreshToken) async {
    if (refreshToken == null || refreshToken.isEmpty) return;
    await _httpClient.post(
      '$_baseUrl/logout',
      data: {'refreshToken': refreshToken},
      options: Options(headers: await TokenStorage.getAuthHeaders()),
    );
  }

  Future<User> fetchProfile() async {
    final response = await _httpClient.get(
      '$_baseUrl/profile',
      options: Options(headers: await TokenStorage.getAuthHeaders()),
    );
    return User.fromJson(Map<String, dynamic>.from(response.data as Map));
  }

  Future<List<User>> getAllUsers() async {
    final response = await _httpClient.get(
      '${ApiConfig.apiUrl}/users',
      options: Options(headers: await TokenStorage.getAuthHeaders()),
    );
    final list = response.data as List<dynamic>;
    return list
        .map((raw) => User.fromJson(Map<String, dynamic>.from(raw as Map)))
        .toList();
  }

  Future<void> updateUserRole(String userId, String role) async {
    await _httpClient.patch(
      '${ApiConfig.apiUrl}/users/$userId/role',
      data: {'role': role},
      options: Options(headers: await TokenStorage.getAuthHeaders()),
    );
  }

  Future<void> deleteUser(String userId) async {
    await _httpClient.delete(
      '${ApiConfig.apiUrl}/users/$userId',
      options: Options(headers: await TokenStorage.getAuthHeaders()),
    );
  }

  Future<User> updateProfile({
    required String userId,
    required Map<String, dynamic> payload,
  }) async {
    final response = await _httpClient.patch(
      '${ApiConfig.apiUrl}/users/$userId',
      data: payload,
      options: Options(headers: await TokenStorage.getAuthHeaders()),
    );

    final data = response.data as Map<String, dynamic>;
    final userData =
        (data['user'] as Map<String, dynamic>?) ?? Map<String, dynamic>.from(data);
    return User.fromJson(userData);
  }

  Future<String?> uploadProfilePicture({
    required String userId,
    required XFile imageFile,
  }) async {
    final formData = FormData();
    formData.files.add(
      MapEntry(
        'profilePicture',
        await MultipartFile.fromFile(imageFile.path, filename: imageFile.name),
      ),
    );

    final response = await _httpClient.post(
      '${ApiConfig.apiUrl}/users/$userId/profile-picture',
      data: formData,
      options: Options(
        headers: {
          ...await TokenStorage.getAuthHeaders(),
          'Content-Type': 'multipart/form-data',
        },
      ),
    );

    final data = response.data as Map<String, dynamic>;
    final photoUrl = data['photoUrl'] as String?;

    final userData = data['user'];
    if (userData != null) {
      final prefs = await SharedPreferences.getInstance();
      final updated = User.fromJson(Map<String, dynamic>.from(userData as Map));
      await prefs.setString('user_data', json.encode(updated.toJson()));
    }

    return photoUrl;
  }

  BackendAuthSession _sessionFromResponse(Map<String, dynamic> data) {
    final accessToken = (data['accessToken'] ?? data['token'] ?? '').toString();
    final refreshToken = data['refreshToken']?.toString();

    final user = User(
      id: (data['_id'] ?? data['id'] ?? '').toString(),
      name: (data['name'] ?? '').toString(),
      email: (data['email'] ?? '').toString(),
      displayName: (data['name'] ?? '').toString(),
      role: (data['role'] ?? 'buyer').toString(),
      registrationFeePaid: data['registrationFeePaid'] as bool? ?? false,
    );

    return BackendAuthSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      user: user,
    );
  }
}
