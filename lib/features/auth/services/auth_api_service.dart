import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart'
    hide User, AuthResponse, AuthException;
import 'package:supabase_flutter/supabase_flutter.dart'
    as supabase
    show AuthResponse, AuthException;
import 'package:zemen/features/profile/data/models/user.dart';
import 'package:zemen/app/config/config.dart';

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
  AuthApiService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<BackendAuthSession> login({
    required String email,
    required String password,
  }) async {
    final supabase.AuthResponse response = await _client.auth
        .signInWithPassword(email: email, password: password);

    if (response.user == null || response.session == null) {
      throw supabase.AuthException('Login failed', statusCode: '401');
    }

    final userProfile = await fetchProfile(response.user!.id);

    return BackendAuthSession(
      accessToken: response.session!.accessToken,
      refreshToken: response.session!.refreshToken,
      user: userProfile,
    );
  }

  Future<BackendAuthSession> register({
    required String name,
    required String email,
    required String password,
    required String role,
    String? businessCategory,
  }) async {
    final supabase.AuthResponse response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {
        'name': name,
        'role': role,
        if (businessCategory != null) 'businessCategory': businessCategory,
      },
    );

    if (response.user == null) {
      throw supabase.AuthException('Registration failed', statusCode: '400');
    }

    // After signup, Supabase might not return a session if email confirmation is enabled.
    // However, we should still create a user profile in our 'users' table if not handled by a trigger.
    // In this migration, we assume a trigger or manual insertion.

    final userProfile = await fetchProfile(response.user!.id);

    return BackendAuthSession(
      accessToken: response.session?.accessToken ?? '',
      refreshToken: response.session?.refreshToken,
      user: userProfile,
    );
  }

  Future<BackendAuthSession> registerSeller({
    required String name,
    required String email,
    required String password,
    required Map<String, dynamic> sellerProfile,
    dynamic
    businessImages, // Not used directly here, handled via Storage if needed
  }) async {
    final supabase.AuthResponse response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'name': name, 'role': 'seller', 'seller_profile': sellerProfile},
    );

    if (response.user == null) {
      throw supabase.AuthException(
        'Seller registration failed',
        statusCode: '400',
      );
    }

    final userProfile = await fetchProfile(response.user!.id);

    return BackendAuthSession(
      accessToken: response.session?.accessToken ?? '',
      refreshToken: response.session?.refreshToken,
      user: userProfile,
    );
  }

  Future<BackendAuthSession> exchangeSocialToken({
    required String idToken,
    required String provider,
    required String email,
    required String name,
    String? accessToken,
    String? photoUrl,
  }) async {
    // Social login is handled by SupabaseAuthProvider directly.
    // This method is kept for compatibility if needed.
    final session = _client.auth.currentSession;
    if (session == null || _client.auth.currentUser == null) {
      throw supabase.AuthException('Social login session not found');
    }

    final userProfile = await fetchProfile(_client.auth.currentUser!.id);

    return BackendAuthSession(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
      user: userProfile,
    );
  }

  Future<void> logout(String? refreshToken) async {
    await _client.auth.signOut();
  }

  /// Sign in with phone number (OTP via SMS)
  Future<void> signInWithPhone(String phoneNumber) async {
    await _client.auth.signInWithOtp(
      phone: phoneNumber,
      shouldCreateUser: true,
    );
  }

  /// Verify OTP from SMS and complete phone sign-in
  Future<BackendAuthSession> verifyPhoneOtp({
    required String phoneNumber,
    required String otp,
  }) async {
    final response = await _client.auth.verifyOTP(
      phone: phoneNumber,
      token: otp,
      type: OtpType.sms,
    );

    // Profile should be created automatically via trigger; if not, ensure it exists
    late BackendAuthSession session;
    try {
      final userProfile = await fetchProfile(response.user!.id);
      session = BackendAuthSession(
        accessToken: response.session!.accessToken,
        refreshToken: response.session!.refreshToken,
        user: userProfile,
      );
    } catch (e) {
      // If profile doesn't exist yet, create a minimal session
      session = BackendAuthSession(
        accessToken: response.session!.accessToken,
        refreshToken: response.session!.refreshToken,
        user: User(
          id: response.user!.id,
          email: response.user!.email ?? '',
          name: response.user!.userMetadata?['name']?.toString() ?? 'User',
          displayName:
              response.user!.userMetadata?['full_name']?.toString() ??
              response.user!.userMetadata?['name']?.toString() ??
              'User',
          role: 'buyer',
        ),
      );
    }
    return session;
  }

  Future<User> fetchProfile([String? userId, bool forceRefresh = false]) async {
    final id = userId ?? _client.auth.currentUser?.id;
    if (id == null) throw supabase.AuthException('Not authenticated');

    try {
      final response = await _client.functions.invoke('user-profile');
      if (response.status == 200 && response.data is Map) {
        final payload = Map<String, dynamic>.from(response.data as Map);
        final userData = payload['user'];
        if (userData is Map) {
          return User.fromJson(Map<String, dynamic>.from(userData));
        }
      }

      // Fallback to a direct read when the edge function is unavailable.
      final query = _client
          .from('profiles')
          .select('*, seller_profile:seller_profiles(*), buyer_profile:buyer_profiles(*)')
          .eq('id', id);
      final directResponse = await query.single();
      return User.fromJson(directResponse);
    } catch (e) {
      // If profile doesn't exist, create it from auth metadata
      final currentUser = _client.auth.currentUser;
      if (currentUser != null && currentUser.id == id) {
        final name =
            currentUser.userMetadata?['full_name']?.toString() ??
            currentUser.userMetadata?['name']?.toString() ??
            currentUser.email?.split('@').first ??
            'User';

        final newUser = {
          'id': id,
          'email': currentUser.email,
          'name': name,
          'display_name': name,
          'role': 'buyer',
        };

        await _client.from('profiles').insert(newUser);

        try {
          await _client.from('buyer_profiles').insert({
            'id': id,
            'registration_fee_paid': false,
          });
        } catch (_) {}

        // Fetch again to ensure we get the full object
        final response = await _client
            .from('profiles')
            .select('*, seller_profile:seller_profiles(*), buyer_profile:buyer_profiles(*)')
            .eq('id', id)
            .single();
        return User.fromJson(response);
      }
      rethrow;
    }
  }

  Future<void> updateProfile(Map<String, dynamic> data) async {
    final user = _client.auth.currentUser;
    if (user == null) throw supabase.AuthException('Not authenticated');

    // Extract core profile keys
    final Map<String, dynamic> profileUpdates = {};
    if (data.containsKey('name')) profileUpdates['name'] = data['name'];
    if (data.containsKey('email')) profileUpdates['email'] = data['email'];
    if (data.containsKey('display_name')) {
      profileUpdates['display_name'] = data['display_name'];
    }
    if (data.containsKey('photo_url')) {
      profileUpdates['photo_url'] = data['photo_url'];
    }
    if (data.containsKey('photoUrl')) {
      profileUpdates['photo_url'] = data['photoUrl'];
    }
    if (data.containsKey('role')) profileUpdates['role'] = data['role'];
    if (data.containsKey('notification_preferences')) {
      profileUpdates['notification_preferences'] =
          data['notification_preferences'];
    }

    if (profileUpdates.isNotEmpty) {
      await _client.from('profiles').update(profileUpdates).eq('id', user.id);
    }

    // Extract seller profile updates if present
    final sellerProfileData = data['seller_profile'] ?? data['sellerProfile'];
    if (sellerProfileData is Map<String, dynamic>) {
      // Map JSON properties to strongly-typed Postgres columns
      final Map<String, dynamic> sellerUpdates = {};
      if (sellerProfileData.containsKey('shopName')) {
        sellerUpdates['shop_name'] = sellerProfileData['shopName'];
      }
      if (sellerProfileData.containsKey('shop_name')) {
        sellerUpdates['shop_name'] = sellerProfileData['shop_name'];
      }

      if (sellerProfileData.containsKey('businessName')) {
        sellerUpdates['business_name'] = sellerProfileData['businessName'];
      }
      if (sellerProfileData.containsKey('business_name')) {
        sellerUpdates['business_name'] = sellerProfileData['business_name'];
      }

      if (sellerProfileData.containsKey('logoUrl')) {
        sellerUpdates['logo_url'] = sellerProfileData['logoUrl'];
      }
      if (sellerProfileData.containsKey('logo_url')) {
        sellerUpdates['logo_url'] = sellerProfileData['logo_url'];
      }

      if (sellerProfileData.containsKey('businessCategory')) {
        sellerUpdates['business_category'] =
            sellerProfileData['businessCategory'];
      }
      if (sellerProfileData.containsKey('business_category')) {
        sellerUpdates['business_category'] =
            sellerProfileData['business_category'];
      }

      if (sellerProfileData.containsKey('businessDescription')) {
        sellerUpdates['business_description'] =
            sellerProfileData['businessDescription'];
      }
      if (sellerProfileData.containsKey('business_description')) {
        sellerUpdates['business_description'] =
            sellerProfileData['business_description'];
      }

      if (sellerProfileData.containsKey('businessType')) {
        sellerUpdates['business_type'] = sellerProfileData['businessType'];
      }
      if (sellerProfileData.containsKey('business_type')) {
        sellerUpdates['business_type'] = sellerProfileData['business_type'];
      }

      if (sellerProfileData.containsKey('businessAddress')) {
        sellerUpdates['business_address'] =
            sellerProfileData['businessAddress'];
      }
      if (sellerProfileData.containsKey('business_address')) {
        sellerUpdates['business_address'] =
            sellerProfileData['business_address'];
      }

      if (sellerProfileData.containsKey('establishedYear')) {
        sellerUpdates['established_year'] =
            sellerProfileData['establishedYear'];
      }
      if (sellerProfileData.containsKey('established_year')) {
        sellerUpdates['established_year'] =
            sellerProfileData['established_year'];
      }

      if (sellerProfileData.containsKey('specialties')) {
        sellerUpdates['specialties'] = sellerProfileData['specialties'];
      }
      if (sellerProfileData.containsKey('businessImages')) {
        sellerUpdates['business_images'] = sellerProfileData['businessImages'];
      }
      if (sellerProfileData.containsKey('business_images')) {
        sellerUpdates['business_images'] = sellerProfileData['business_images'];
      }

      // Also allow any dynamic fields that are standard
      sellerProfileData.forEach((key, val) {
        final snakeKey = key.replaceAllMapped(
          RegExp(r'[A-Z]'),
          (match) => '_${match.group(0)!.toLowerCase()}',
        );
        if (!sellerUpdates.containsKey(snakeKey)) {
          const allowedColumns = {
            'shop_name',
            'business_name',
            'logo_url',
            'rating',
            'total_sales',
            'business_category',
            'is_verified',
            'business_images',
            'registration_type',
            'approval_status',
            'specialties',
            'business_description',
            'business_type',
            'business_address',
            'established_year',
            'followers_count',
            'reports_count',
          };
          if (allowedColumns.contains(snakeKey)) {
            sellerUpdates[snakeKey] = val;
          }
        }
      });

      if (sellerUpdates.isNotEmpty) {
        await _client.from('seller_profiles').upsert({
          'id': user.id,
          ...sellerUpdates,
        });
      }
    }
  }

  Future<String> uploadProfilePicture(String filePath) async {
    final user = _client.auth.currentUser;
    if (user == null) throw supabase.AuthException('Not authenticated');

    try {
      final cloudName = CloudinaryConfig.cloudName;
      final uploadPreset = CloudinaryConfig.avatarUploadPreset;

      if (cloudName.isEmpty) {
        throw Exception('Cloudinary Cloud Name is not configured in .env');
      }

      final file = File(filePath);
      final url = Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');
      
      final request = http.MultipartRequest('POST', url)
        ..fields['upload_preset'] = uploadPreset
        ..fields['public_id'] = 'avatar_${user.id}'
        ..files.add(await http.MultipartFile.fromPath('file', file.path));

      final response = await request.send();
      final responseData = await response.stream.toBytes();
      final responseString = String.fromCharCodes(responseData);
      final jsonResponse = jsonDecode(responseString);

      if (response.statusCode == 200) {
        final imageUrl = jsonResponse['secure_url'];
        await updateProfile({'photo_url': imageUrl});
        return imageUrl;
      } else {
        throw Exception('Cloudinary upload failed: ${jsonResponse['error']['message']}');
      }
    } catch (e) {
      throw Exception('Error uploading profile picture to Cloudinary: $e');
    }
  }

  // Admin Methods
  Future<List<User>> getAllUsers() async {
    final response = await _client.from('profiles').select(
      '*, seller_profile:seller_profiles(*), buyer_profile:buyer_profiles(*)',
    );
    final List<dynamic> data = response;
    return data.map((u) => User.fromJson(u)).toList();
  }

  Future<void> updateUserRole(String userId, String role) async {
    await _client.from('profiles').update({'role': role}).eq('id', userId);
  }

  Future<void> deleteUser(String userId) async {
    await _client.from('profiles').delete().eq('id', userId);
  }

  Future<void> markRegistrationFeePaid(
    String userId, {
    String? paymentMethod,
    String? transactionId,
  }) async {
    final updateData = {
      'registration_fee_paid': true,
      'registration_payment_method': paymentMethod,
      'registration_transaction_id': transactionId,
      'registration_paid_at': DateTime.now().toIso8601String(),
    };

    try {
      // First try update (since row should be initialized on signup under standard conditions)
      // This only requires UPDATE permission on the existing row
      final response = await _client
          .from('buyer_profiles')
          .update(updateData)
          .eq('id', userId)
          .select();

      if (response == null || (response as List).isEmpty) {
        // If update returned empty, it means the row does not exist yet. Try to insert it.
        await _client.from('buyer_profiles').insert({
          'id': userId,
          ...updateData,
        });
      }
    } catch (e) {
      // Fallback: If both fail, attempt direct upsert as a last resort
      await _client.from('buyer_profiles').upsert({
        'id': userId,
        ...updateData,
      });
    }
  }
}
