import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter_signin_button/button_list.dart';
import 'package:flutter_signin_button/button_view.dart';
import '../../services/authentication/core/auth_service.dart';
import 'package:logger/logger.dart';

// Import SocialAuthService from register_screen or create it here if needed
import 'register_screen.dart';

final logger = Logger();

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  LoginScreenState createState() => LoginScreenState();
}

class LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isGoogleLoading = false;
  bool _isFacebookLoading = false;
  bool _isLoading = false;
  String? _errorMessage;
  
  Future<void> _login() async {
    // Clear previous errors
    setState(() {
      _errorMessage = null;
    });
    
    // Use form validation
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Show loading state
    setState(() {
      _isLoading = true;
    });

    try {
      // Use the new consolidated auth service
      final success = await ref.read(authServiceProvider.notifier).login(
        email: _emailController.text,
        password: _passwordController.text
      );
      
      if (success && mounted) {
        // Navigate to home screen on success
        GoRouter.of(context).goNamed('home');
      } else if (!success && mounted) {
        // If login failed but no exception was thrown, the error is in the state
        final error = ref.read(authServiceProvider).errorMessage;
        if (error != null) {
          setState(() {
            _errorMessage = error;
          });
        } else {
          setState(() {
            _errorMessage = "Login failed. Please check your credentials and try again.";
          });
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
      logger.e('Login error: $e');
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
    // Use the new auth service provider instead of the old one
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
        title: const Text('Login'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 30),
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
                    Icons.shopping_bag_outlined,
                    size: 40,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: Text(
                  'Welcome to Zemen',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Sign in to continue shopping',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: Colors.grey[600],
                  ),
                ),
              ),
              const SizedBox(height: 40),
              // Email Field with validation
              TextFormField(
                controller: _emailController,
                decoration: InputDecoration(
                  labelText: 'Email',
                  hintText: 'Enter your email',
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
              const SizedBox(height: 20),
              // Password Field with validation
              TextFormField(
                controller: _passwordController,
                decoration: InputDecoration(
                  labelText: 'Password',
                  hintText: 'Enter your password',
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
                    return 'Please enter your password';
                  }
                  return null;
                },
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    // Handle forgot password
                  },
                  child: const Text('Forgot Password?'),
                ),
              ),
              // Show custom error message if available, otherwise show authState error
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
                      const SizedBox(width: 10),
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
              // Login Button
              SizedBox(
                height: 55,
                child: authState.isLoading || _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : ElevatedButton(
                        onPressed: _login,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: Colors.white,
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Login', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
              ),
              const SizedBox(height: 20),
              
              // Or divider
              Row(
                children: [
                  const Expanded(child: Divider()),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text('OR', style: TextStyle(color: Colors.grey[600])),
                  ),
                  const Expanded(child: Divider()),
                ],
              ),
              
              const SizedBox(height: 20),
              
              // Social login buttons with loading states
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: _isGoogleLoading
                    ? const Center(child: CircularProgressIndicator())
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
                    ? const Center(child: CircularProgressIndicator())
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
              // Register Link
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Don't have an account?"),
                  TextButton(
                    onPressed: () {
                      GoRouter.of(context).goNamed('register');
                    },
                    child: Text(
                      "Register",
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
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}