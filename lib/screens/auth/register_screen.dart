import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import 'package:flutter_signin_button/flutter_signin_button.dart';
import '../../services/authentication/core/auth_service.dart';
import '../../utils/token_storage.dart';
import '../../constants/config.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';

final logger = Logger();

// Provider for social authentication services
final socialAuthServiceProvider = Provider<SocialAuthService>((ref) {
  final authService = ref.read(authServiceProvider.notifier);
  return SocialAuthService(authService);
});

// Class to handle social authentication
class SocialAuthService {
  final AuthService _authService;
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    // Configure with client ID for web platform (will be ignored on other platforms)
    clientId: OAuthConfig.googleWebClientId,
    scopes: ['email', 'profile'],
  );
  final firebase_auth.FirebaseAuth _firebaseAuth = firebase_auth.FirebaseAuth.instance;
  
  SocialAuthService(this._authService);

  Future<void> signInWithGoogle() async {
    try {
      logger.d('Google sign-in initiated');
      
      // Begin Google sign in flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        // User canceled the sign-in process
        throw Exception('Sign in canceled by user');
      }
      
      // Get Google authentication
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      
      // Create Firebase credential
      final credential = firebase_auth.GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      
      // Sign in to Firebase
      final userCredential = await _firebaseAuth.signInWithCredential(credential);
      final user = userCredential.user;
      
      if (user == null) {
        throw Exception('Failed to authenticate with Google');
      }
      
      // Get id token for backend authentication
      final idToken = await user.getIdToken();
      
      // Authenticate with your backend
      await _authenticateWithBackend(
        idToken: idToken ?? '',
        authProvider: 'google',
        name: user.displayName ?? '',
        email: user.email ?? '',
      );
      
      logger.d('Google sign-in successful for ${user.email}');
    } catch (e) {
      logger.e('Google sign-in error: $e');
      rethrow;
    }
  }

  Future<void> signInWithFacebook() async {
    try {
      logger.d('Facebook sign-in initiated');
      
      // Begin Facebook login flow
      final LoginResult result = await FacebookAuth.instance.login();
      
      if (result.status != LoginStatus.success) {
        throw Exception('Facebook login failed: ${result.message}');
      }
      
      // Get access token
      final accessToken = result.accessToken?.token;
      if (accessToken == null) {
        throw Exception('Facebook access token is null');
      }
      
      // Create Firebase credential
      final credential = firebase_auth.FacebookAuthProvider.credential(accessToken);
      
      // Sign in to Firebase
      final userCredential = await _firebaseAuth.signInWithCredential(credential);
      final user = userCredential.user;
      
      if (user == null) {
        throw Exception('Failed to authenticate with Facebook');
      }
      
      // Get user profile data
      final userData = await FacebookAuth.instance.getUserData();
      
      // Get id token for backend authentication
      final idToken = await user.getIdToken();
      
      // Authenticate with your backend
      await _authenticateWithBackend(
        idToken: idToken ?? '',
        authProvider: 'facebook',
        name: userData['name'] ?? user.displayName ?? '',
        email: userData['email'] ?? user.email ?? '',
      );
      
      logger.d('Facebook sign-in successful for ${user.email}');
    } catch (e) {
      logger.e('Facebook sign-in error: $e');
      rethrow;
    }
  }
  
  // Helper method to authenticate with backend
  Future<void> _authenticateWithBackend({
    required String idToken,
    required String authProvider,
    required String name,
    required String email,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.authUrl}/social-login'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'idToken': idToken,
          'provider': authProvider,
          'name': name,
          'email': email,
        }),
      );
      
      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        
        // Get tokens from response
        final accessToken = responseData['accessToken'] ?? responseData['token'];
        final refreshToken = responseData['refreshToken'];
        
        if (accessToken == null) {
          throw Exception('Invalid social login response: missing access token');
        }
        
        // Save tokens using the improved TokenStorage
        await TokenStorage.saveAccessToken(accessToken);
        if (refreshToken != null) {
          await TokenStorage.saveRefreshToken(refreshToken);
        }
        
        // Use _authService to update user state
        if (responseData['user'] != null) {
          await _authService.updateUserState(responseData['user']);
        } else {
          // Create basic user object if server doesn't return user data
          await _authService.updateUserState({
            'name': name,
            'email': email,
            'role': 'buyer',
            'id': responseData['_id'] ?? responseData['userId'] ?? 'unknown',
          });
        }
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['message'] ?? 'Social authentication failed');
      }
    } catch (e) {
      logger.e('Backend authentication error: $e');
      rethrow;
    }
  }
}

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  RegisterScreenState createState() => RegisterScreenState();
}

class RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isGoogleLoading = false;
  bool _isFacebookLoading = false;
  String _selectedRole = 'buyer'; // Default role selection

  Future<void> _register() async {
    // Clear previous errors
    setState(() {
      _errorMessage = null;
    });
    
    // Use form validation instead of manual checks
    if (!_formKey.currentState!.validate()) {
      return;
    }
    
    if (_passwordController.text != _confirmPasswordController.text) {
      setState(() {
        _errorMessage = "Passwords don't match";
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Use the new consolidated auth service
      final authService = ref.read(authServiceProvider.notifier);
      final success = await authService.register(
        name: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
        role: _selectedRole, // Pass the selected role
      );
      
      if (success) {
        if (mounted) {
          GoRouter.of(context).goNamed('home');
        }
      } else {
        if (mounted) {
          // Check for error in the auth state
          final error = ref.read(authServiceProvider).errorMessage;
          if (error != null) {
            setState(() {
              _errorMessage = error;
            });
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Registration failed. Please try again.')),
            );
          }
        }
      }
    } catch (e) {
      if (!mounted) return;
      
      setState(() {
        // Provide more specific error messages based on exception type
        if (e is SocketException) {
          _errorMessage = "No internet connection. Please try again when you're online.";
        } else if (e is http.ClientException) {
          _errorMessage = "Connection problem. Please try again later.";
        } else if (e is FormatException) {
          _errorMessage = "Unexpected response from server. Please try again.";
        } else {
          // Extract message from exception if possible
          final message = e.toString();
          _errorMessage = message.contains('Exception:') 
              ? message.split('Exception:')[1].trim() 
              : "An unexpected error occurred. Please try again.";
        }
      });
      logger.e('Registration error: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _isGoogleLoading = true;
      _errorMessage = null;
    });

    try {
      await ref.read(socialAuthServiceProvider).signInWithGoogle();
      if (mounted) {
        GoRouter.of(context).goNamed('home');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = "Google sign-in failed. Please try again.";
      });
      logger.e('Google sign-in error: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isGoogleLoading = false;
        });
      }
    }
  }

  Future<void> _signInWithFacebook() async {
    setState(() {
      _isFacebookLoading = true;
      _errorMessage = null;
    });

    try {
      await ref.read(socialAuthServiceProvider).signInWithFacebook();
      if (mounted) {
        GoRouter.of(context).goNamed('home');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = "Facebook sign-in failed. Please try again.";
      });
      logger.e('Facebook sign-in error: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isFacebookLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Use the new auth service provider
    final authState = ref.watch(authServiceProvider);
    final theme = Theme.of(context);
    
    // Redirect to home if already authenticated
    if (authState.isAuthenticated) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        GoRouter.of(context).goNamed('home');
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Account'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),
              // Logo or Brand Icon
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withAlpha((0.1 * 255).toInt()),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.person_add_outlined,
                    size: 40,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Center(
                child: Text(
                  'Join Zemen',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Create your account to get started',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: Colors.grey[600],
                  ),
                ),
              ),
              const SizedBox(height: 30),
              // Name Field - Using TextFormField with validation
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Full Name',
                  hintText: 'Enter your full name',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                  prefixIcon: const Icon(Icons.person_outline),
                  contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                ),
                keyboardType: TextInputType.name,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              // Email Field - With email validation
              TextFormField(
                controller: _emailController,
                decoration: InputDecoration(
                  labelText: 'Email',
                  hintText: 'Enter your email address',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                  prefixIcon: const Icon(Icons.email_outlined),
                  contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                ),
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your email';
                  }
                  // Basic email validation
                  final emailRegExp = RegExp(r'^[^@]+@[^@]+\.[^@]+');
                  if (!emailRegExp.hasMatch(value)) {
                    return 'Please enter a valid email address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              // Password Field - With password strength validation
              TextFormField(
                controller: _passwordController,
                decoration: InputDecoration(
                  labelText: 'Password',
                  hintText: 'Create a secure password',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                ),
                obscureText: _obscurePassword,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a password';
                  }
                  if (value.length < 6) {
                    return 'Password must be at least 6 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              // Confirm Password Field
              TextFormField(
                controller: _confirmPasswordController,
                decoration: InputDecoration(
                  labelText: 'Confirm Password',
                  hintText: 'Confirm your password',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureConfirmPassword ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscureConfirmPassword = !_obscureConfirmPassword;
                      });
                    },
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                ),
                obscureText: _obscureConfirmPassword,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please confirm your password';
                  }
                  if (value != _passwordController.text) {
                    return 'Passwords don\'t match';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              // Role Selection
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Select Role',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: RadioListTile<String>(
                          title: const Text('Buyer'),
                          value: 'buyer',
                          groupValue: _selectedRole,
                          onChanged: (value) {
                            setState(() {
                              _selectedRole = value!;
                            });
                          },
                        ),
                      ),
                      Expanded(
                        child: RadioListTile<String>(
                          title: const Text('Seller'),
                          value: 'seller',
                          groupValue: _selectedRole,
                          onChanged: (value) {
                            setState(() {
                              _selectedRole = value!;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (_errorMessage != null || authState.errorMessage != null)
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 12.0),
                  padding: const EdgeInsets.all(10.0),
                  decoration: BoxDecoration(
                    color: Colors.red[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red[200]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _errorMessage ?? authState.errorMessage ?? 'An error occurred',
                          style: TextStyle(color: Colors.red[700]),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 24),
              // Register Button
              SizedBox(
                height: 55,
                child: _isLoading || authState.isLoading
                    ? Center(child: CircularProgressIndicator())
                    : ElevatedButton(
                        onPressed: _register,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: Colors.white,
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Register', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
              ),
              const SizedBox(height: 20),
              
              // Or divider
              Row(
                children: [
                  Expanded(child: Divider()),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text('OR', style: TextStyle(color: Colors.grey[600])),
                  ),
                  Expanded(child: Divider()),
                ],
              ),
              
              const SizedBox(height: 20),
              
              // Social login buttons with loading state
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: _isGoogleLoading
                    ? Center(child: CircularProgressIndicator())
                    : SignInButton(
                        Buttons.Google,
                        onPressed: _signInWithGoogle,
                        text: "Continue with Google",
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
              ),
              
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: _isFacebookLoading
                    ? Center(child: CircularProgressIndicator())
                    : SignInButton(
                        Buttons.Facebook,
                        onPressed: _signInWithFacebook,
                        text: "Continue with Facebook",
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
              ),
              
              const SizedBox(height: 20),
              // Login Link
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text("Already have an account?"),
                  TextButton(
                    onPressed: () {
                      GoRouter.of(context).goNamed('login');
                    },
                    child: Text(
                      "Login",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }
}