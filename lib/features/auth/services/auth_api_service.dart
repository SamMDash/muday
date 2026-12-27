import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart'
    hide User, AuthResponse, AuthException;
import 'package:supabase_flutter/supabase_flutter.dart'
    as supabase
    show AuthResponse, AuthException, User;
import 'package:zemen/features/profile/data/models/user.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/core/utils/app_logger.dart';
import 'package:flutter/foundation.dart';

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
  final ModuleLogger _logger = AppLogger.getModuleLogger('AuthApiService');

  /// Signs in via email/password. Profile loading and state updates are handled
  /// exclusively by the [AuthService] stream listener on [onAuthStateChange].
  Future<void> login({required String email, required String password}) async {
    final cleanEmail = email.trim().toLowerCase();
    final supabase.AuthResponse response = await _client.auth
        .signInWithPassword(email: cleanEmail, password: password);

    if (response.user == null || response.session == null) {
      throw supabase.AuthException('Login failed', statusCode: '401');
    }
  }

  Future<void> resendSignupConfirmation(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty) {
      throw const supabase.AuthException('Email is required');
    }

    await _client.auth.resend(
      type: OtpType.signup,
      email: cleanEmail,
      emailRedirectTo: kIsWeb
          ? SupabaseConfig.webOrigin
          : OAuthConfig.supabaseRedirectUrl,
    );
  }

  /// Registers a new buyer account. Profile loading is handled by the
  /// [AuthService] stream listener once the session is established.
  /// Returns (success, needsEmailConfirmation)
  Future<(bool, bool)> register({
    required String name,
    required String email,
    required String password,
    required String role,
    String? businessCategory,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    _logger.i('Starting buyer email signup');
    try {
      final supabase.AuthResponse response = await _client.auth.signUp(
        email: cleanEmail,
        password: password,
        emailRedirectTo: kIsWeb
            ? SupabaseConfig.webOrigin
            : OAuthConfig.supabaseRedirectUrl,
        data: {
          'name': name,
          'role': role,
          if (businessCategory != null) 'businessCategory': businessCategory,
        },
      );
      _logger.i('Buyer signup request completed; confirmationRequired=${response.session == null}');

      if (response.user == null) {
        _logger.e('Registration failed: response.user is null');
        throw supabase.AuthException('Registration failed', statusCode: '400');
      }

      final needsEmailConfirmation = response.session == null;
      if (needsEmailConfirmation) {
        _logger.i(
          'SignUp sent the initial confirmation email; no duplicate resend is needed.',
        );
      }

      return (true, needsEmailConfirmation);
    } catch (e) {
      final code = e is supabase.AuthException ? (e.statusCode ?? 'auth_error') : 'unexpected_error';
      _logger.e('Buyer signup failed ($code)');
      rethrow;
    }
  }

  /// Registers a new seller account. Profile loading is handled by the
  /// [AuthService] stream listener once the session is established.
  /// Returns (success, needsEmailConfirmation)
  Future<(bool, bool)> registerSeller({
    required String name,
    required String email,
    required String password,
    required Map<String, dynamic> sellerProfile,
    dynamic
    businessImages, // Not used directly here, handled via Storage if needed
  }) async {
    final normalizedSellerProfile = Map<String, dynamic>.from(sellerProfile);
    normalizedSellerProfile['registrationType'] =
        normalizedSellerProfile['registrationType'] ?? 'self-registered';
    normalizedSellerProfile['approvalStatus'] =
        normalizedSellerProfile['approvalStatus'] ?? 'pending';
    normalizedSellerProfile['isVerified'] =
        normalizedSellerProfile['isVerified'] ?? false;
    final cleanEmail = email.trim().toLowerCase();
    _logger.i('Starting seller email signup');
    try {
      final supabase.AuthResponse response = await _client.auth.signUp(
        email: cleanEmail,
        password: password,
        emailRedirectTo: kIsWeb
            ? SupabaseConfig.webOrigin
            : OAuthConfig.supabaseRedirectUrl,
        data: {
          'name': name,
          'role': 'seller',
          'seller_profile': normalizedSellerProfile,
        },
      );
      _logger.i('Seller signup request completed; confirmationRequired=${response.session == null}');

      if (response.user == null) {
        _logger.e('Seller registration failed: no user returned');
        throw supabase.AuthException(
          'Seller registration failed',
          statusCode: '400',
        );
      }

      final needsEmailConfirmation = response.session == null;
      if (needsEmailConfirmation) {
        _logger.i(
          'Seller signUp sent the initial confirmation email; no duplicate resend is needed.',
        );
      }

      return (true, needsEmailConfirmation);
    } catch (e) {
      final code = e is supabase.AuthException ? (e.statusCode ?? 'auth_error') : 'unexpected_error';
      _logger.e('Seller signup failed ($code)');
      rethrow;
    }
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

  /// Creates a profile from Supabase Auth metadata using atomic upsert
  /// Handles the case where auth user exists but profile doesn't
  /// First checks if profile exists, only creates if it doesn't
  Future<User> createProfileFromAuth(supabase.User authUser) async {
    // First, try to fetch existing profile
    try {
      return await fetchProfile(authUser.id);
    } catch (e) {
      // Profile doesn't exist, create it
      final name =
          authUser.userMetadata?['name']?.toString() ??
          authUser.userMetadata?['full_name']?.toString() ??
          authUser.email?.split('@').first ??
          'User';

      final newProfile = {
        'id': authUser.id,
        'email': authUser.email,
        'name': name,
        'display_name': name,
        'role': 'buyer',
        'created_at': DateTime.now().toIso8601String(),
      };

      // Upsert profiles table (single atomic operation)
      await _client.from('profiles').upsert(newProfile);

      // Upsert buyer_profiles (single atomic operation, no need for try-catch)
      await _client.from('buyer_profiles').upsert({
        'id': authUser.id,
        'registration_fee_paid': false,
      });

      // Fetch the complete profile with all relations
      final response =
          await _client
              .from('profiles')
              .select(
                '*, seller_profile:seller_profiles(*), buyer_profile:buyer_profiles(*)',
              )
              .eq('id', authUser.id)
              .single();

      return User.fromJson(response);
    }
  }

  Future<User> fetchProfile([String? userId, bool forceRefresh = false]) async {
    final id = userId ?? _client.auth.currentUser?.id;
    if (id == null) throw supabase.AuthException('Not authenticated');

    try {
      // Attempt to fetch profile via the user-profile edge function
      try {
        final response = await _client.functions.invoke('user-profile');
        if (response.status == 200 && response.data is Map) {
          final payload = Map<String, dynamic>.from(response.data as Map);
          final userData = payload['user'];
          if (userData is Map) {
            return User.fromJson(Map<String, dynamic>.from(userData));
          }
        }
      } catch (edgeFunctionException) {
        // Log the error and fall back to a direct database query
        // (Happens when the edge function is not deployed or not running locally)
        debugPrint(
          'Edge function user-profile invocation failed, falling back to direct query: $edgeFunctionException',
        );
      }

      // Fallback to a direct read when the edge function is unavailable or fails.
      final query = _client
          .from('profiles')
          .select(
            '*, seller_profile:seller_profiles(*), buyer_profile:buyer_profiles(*)',
          )
          .eq('id', id);
      final directResponse = await query.single();
      return User.fromJson(directResponse);
    } catch (e) {
      // If profile doesn't exist, throw and let the caller handle profile creation
      rethrow;
    }
  }

  Future<void> updateProfile(Map<String, dynamic> data) async {
    final user = _client.auth.currentUser;
    if (user == null) throw supabase.AuthException('Not authenticated');

    _logger.i('Updating profile fields: ${data.keys.join(', ')}');

    // Email changes must go through Supabase Auth so its confirmation and
    // identity lifecycle remain authoritative. The database trigger mirrors
    // the confirmed address into profiles after Auth commits the change.
    final requestedEmail = data['email']?.toString().trim().toLowerCase();
    if (requestedEmail != null &&
        requestedEmail.isNotEmpty &&
        requestedEmail != user.email?.toLowerCase()) {
      await _client.auth.updateUser(
        UserAttributes(email: requestedEmail),
        emailRedirectTo: kIsWeb
            ? SupabaseConfig.webOrigin
            : OAuthConfig.supabaseRedirectUrl,
      );
    }

    // Extract core profile keys (email and role are intentionally excluded).
    final Map<String, dynamic> profileUpdates = {};
    if (data.containsKey('name')) profileUpdates['name'] = data['name'];
    if (data.containsKey('display_name')) {
      profileUpdates['display_name'] = data['display_name'];
    }
    if (data.containsKey('photo_url')) {
      profileUpdates['photo_url'] = data['photo_url'];
    }
    if (data.containsKey('photoUrl')) {
      profileUpdates['photo_url'] = data['photoUrl'];
    }
    if (data.containsKey('phone_number')) {
      profileUpdates['phone_number'] = data['phone_number'];
    }
    if (data.containsKey('phoneNumber')) {
      profileUpdates['phone_number'] = data['phoneNumber'];
    }
    if (data.containsKey('role')) profileUpdates['role'] = data['role'];
    if (data.containsKey('notification_preferences')) {
      profileUpdates['notification_preferences'] =
          data['notification_preferences'];
    }

    if (profileUpdates.isNotEmpty) {
      _logger.i('Updating profiles table fields: ${profileUpdates.keys.join(', ')}');
      await _client.from('profiles').update(profileUpdates).eq('id', user.id);
    }

    // Extract seller profile updates if present
    final sellerProfileData = data['seller_profile'] ?? data['sellerProfile'];
    if (sellerProfileData is Map<String, dynamic>) {
      _logger.i('Updating seller profile fields: ${sellerProfileData.keys.join(', ')}');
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
      if (sellerProfileData.containsKey('website')) {
        sellerUpdates['website'] = sellerProfileData['website'];
      }
      if (sellerProfileData.containsKey('socialMedia')) {
        sellerUpdates['social_media'] = sellerProfileData['socialMedia'];
      }
      if (sellerProfileData.containsKey('social_media')) {
        sellerUpdates['social_media'] = sellerProfileData['social_media'];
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
            'business_category',
            'business_images',
            'specialties',
            'business_description',
            'business_type',
            'business_address',
            'established_year',
            'website',
            'social_media',
          };
          if (allowedColumns.contains(snakeKey)) {
            sellerUpdates[snakeKey] = val;
          }
        }
      });

      if (sellerUpdates.isNotEmpty) {
        _logger.i('Updating seller_profiles fields: ${sellerUpdates.keys.join(', ')}');
        // First, check if seller profile exists
        final existingProfile =
            await _client
                .from('seller_profiles')
                .select()
                .eq('id', user.id)
                .maybeSingle();

        if (existingProfile == null) {
          // Need to insert a new profile with all required NOT NULL fields
          _logger.i('Creating new seller profile for user ${user.id}');
          // Get user's profile data for defaults
          final userProfile =
              await _client
                  .from('profiles')
                  .select('name, display_name')
                  .eq('id', user.id)
                  .single();

          await _client.from('seller_profiles').insert({
            'id': user.id,
            'shop_name':
                userProfile['display_name'] ??
                userProfile['name'] ??
                'Unknown Shop',
            'business_name':
                userProfile['display_name'] ??
                userProfile['name'] ??
                'Unknown Business',
            ...sellerUpdates,
          });
        } else {
          // Update existing profile
          _logger.i('Updating existing seller profile for user ${user.id}');
          await _client
              .from('seller_profiles')
              .update(sellerUpdates)
              .eq('id', user.id);
        }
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
      final url = Uri.parse(
        'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
      );

      final request =
          http.MultipartRequest('POST', url)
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
        throw Exception(
          'Cloudinary upload failed: ${jsonResponse['error']['message']}',
        );
      }
    } catch (e) {
      throw Exception('Error uploading profile picture to Cloudinary: $e');
    }
  }

  Future<String> uploadSellerImage(String filePath) async {
    final cloudName = CloudinaryConfig.cloudName;
    final uploadPreset = CloudinaryConfig.avatarUploadPreset;
    final request =
        http.MultipartRequest(
            'POST',
            Uri.parse(
              'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
            ),
          )
          ..fields['upload_preset'] = uploadPreset
          ..fields['public_id'] =
              'seller_${DateTime.now().microsecondsSinceEpoch}'
          ..files.add(await http.MultipartFile.fromPath('file', filePath));

    final response = await request.send();
    final responseData = await response.stream.toBytes();
    final jsonResponse = jsonDecode(String.fromCharCodes(responseData));
    if (response.statusCode != 200) {
      throw Exception(
        'Seller image upload failed: ${jsonResponse['error']?['message'] ?? response.reasonPhrase}',
      );
    }
    return jsonResponse['secure_url'].toString();
  }

  Future<void> updateSellerVerification({
    required String userId,
    required bool isVerified,
    required String approvalStatus,
    required String registrationType,
  }) async {
    final profile =
        await _client
            .from('profiles')
            .select('name, display_name')
            .eq('id', userId)
            .maybeSingle();

    final shopName =
        profile?['display_name']?.toString() ??
        profile?['name']?.toString() ??
        'Unknown Shop';

    final updateData = {
      'id': userId,
      'shop_name': shopName,
      'business_name': shopName,
      'is_verified': isVerified,
      'approval_status': approvalStatus,
      'registration_type': registrationType,
    };

    final existingProfile =
        await _client
            .from('seller_profiles')
            .select('id')
            .eq('id', userId)
            .maybeSingle();

    if (existingProfile == null) {
      await _client.from('seller_profiles').insert(updateData);
    } else {
      await _client.from('seller_profiles').update(updateData).eq('id', userId);
    }
  }

  // Admin Methods
  Future<List<User>> getAllUsers() async {
    final response = await _client
        .from('profiles')
        .select(
          '*, seller_profile:seller_profiles(*), buyer_profile:buyer_profiles(*)',
        );
    final List<dynamic> data = response;
    return data.map((u) => User.fromJson(u)).toList();
  }

  Future<void> updateUserRole(
    String userId,
    String role, {
    bool? markVerified,
  }) async {
    final normalizedRole = role.trim().toLowerCase();
    if (userId.trim().isEmpty ||
        !const {'buyer', 'seller', 'admin'}.contains(normalizedRole)) {
      throw ArgumentError('A valid user and account role are required.');
    }

    final result = await _client.rpc(
      'admin_update_user_role',
      params: {
        'p_user_id': userId,
        'p_role': normalizedRole,
        'p_mark_verified': markVerified ?? true,
      },
    );

    if (result is! Map || result['success'] != true) {
      throw StateError('The account role could not be updated.');
    }
  }

  Future<void> deleteUser(String userId) async {
    final response = await _client.functions.invoke(
      'admin-delete-user',
      body: {'userId': userId},
    );
    final payload = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{};
    if (response.status < 200 || response.status >= 300 ||
        payload['success'] != true) {
      final error = payload['error'] ?? response.data;
      throw Exception('Account deletion failed: $error');
    }
  }

  Future<void> requestAccountDeletion() async {
    final response = await _client.functions.invoke('request-account-deletion');
    final payload = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{};
    if (response.status < 200 || response.status >= 300 ||
        payload['success'] != true) {
      throw StateError(payload['error']?.toString() ??
          'Could not send the account deletion confirmation email.');
    }
  }

  Future<void> confirmAccountDeletion(String token) async {
    final response = await _client.functions.invoke(
      'delete-account',
      body: {'token': token},
    );
    final payload = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{};
    if (response.status < 200 || response.status >= 300 ||
        payload['success'] != true) {
      throw StateError(payload['message']?.toString() ??
          payload['error']?.toString() ??
          'The account deletion confirmation could not be completed.');
    }
  }

  Future<void> markRegistrationFeePaid(
    String userId, {
    String? paymentMethod,
    String? transactionId,
  }) async {
    // Client-side direct updates to registration_fee_paid are strictly blocked by RLS / trigger
    // for payment integrity. Membership activation must occur via backend Edge Functions
    // (validate-iap-receipt) using the activate_membership RPC.
    throw UnsupportedError(
      'Direct client-side membership updates are disabled for payment integrity. '
      'Use server-verified in-app purchase or payment gateway verification.',
    );
  }
}
