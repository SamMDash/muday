import 'dart:io' show SocketException;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';

import '../../services/auth_service.dart';
import 'package:zemen/shared/widgets/app_logo.dart';
import 'package:zemen/shared/widgets/social_sign_in_buttons.dart';
import 'package:zemen/core/services/security/security_service.dart';

final logger = Logger();

class RegisterScreen extends ConsumerStatefulWidget {
  final String? initialEmail;

  const RegisterScreen({super.key, this.initialEmail});

  @override
  RegisterScreenState createState() => RegisterScreenState();
}

class RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final FocusNode _nameFocusNode = FocusNode();
  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();
  final FocusNode _confirmPasswordFocusNode = FocusNode();
  bool _isLoading = false;
  String? _errorMessage;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  // Warm palette derived from the Ethiopian illustration background
  static const Color _warmCream = Color(0xFFF5EDE6);
  static const Color _warmGold = Color(0xFFC8956C);
  static const Color _warmBrown = Color(0xFF7A4A2E);

  @override
  void initState() {
    super.initState();
    if (widget.initialEmail != null) {
      _emailController.text = widget.initialEmail!;
    }
  }

  Future<void> _register() async {
    setState(() {
      _errorMessage = null;
    });

    logger.i('Register button pressed with email: ${_emailController.text}');

    if (!_formKey.currentState!.validate()) {
      logger.w('Form validation failed');
      return;
    }

    if (_passwordController.text != _confirmPasswordController.text) {
      setState(() {
        _errorMessage = "Passwords don't match";
      });
      logger.w('Passwords do not match');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      logger.i(
        'Calling authService.register with email: ${_emailController.text}',
      );
      final authService = ref.read(authServiceProvider.notifier);
      final (success, needsEmailConfirmation) = await authService.register(
        name: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
        role: 'buyer', // All registrations through this screen are buyers
      );
      logger.i(
        'authService.register returned: success=$success, needsEmailConfirmation=$needsEmailConfirmation',
      );

      if (success) {
        if (mounted) {
          // First, stop loading
          setState(() {
            _isLoading = false;
          });
          if (needsEmailConfirmation) {
            // Show dialog after the frame completes
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (context) => AlertDialog(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    title: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _warmGold.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.email_outlined,
                            color: _warmBrown,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Text(
                          'Check Your Email',
                          style: TextStyle(
                            color: _warmBrown,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'We\'ve sent a confirmation email to:',
                          style: TextStyle(
                            color: _warmBrown.withValues(alpha: 0.8),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 8,
                            horizontal: 16,
                          ),
                          decoration: BoxDecoration(
                            color: _warmGold.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _emailController.text,
                            style: const TextStyle(
                              color: _warmBrown,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Please click the link in the email to verify your Zemen account. If you don\'t see it in your inbox, be sure to check your spam or junk folder.',
                          style: TextStyle(
                            color: _warmBrown.withValues(alpha: 0.75),
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                    actions: [
                      FilledButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          context.goNamed('login');
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: _warmBrown,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 14,
                          ),
                        ),
                        child: const Text(
                          'Got it',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }
            });
          } else {
            // Auto-login case - show success and navigate
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Welcome to Zemen!'),
                backgroundColor: Colors.green,
                duration: Duration(seconds: 3),
              ),
            );
            // Navigate to home (handled by auth state listener)
          }
        }
      } else {
        if (mounted) {
          final error = ref.read(authServiceProvider).errorMessage;
          logger.e('Registration failed with error: $error');
          if (error != null) {
            setState(() {
              _errorMessage = error;
            });
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Registration failed. Please try again.'),
              ),
            );
          }
        }
      }
    } catch (e) {
      logger.e(
        'Exception during registration: $e',
        stackTrace: StackTrace.current,
      );
      if (!mounted) return;

      setState(() {
        if (e is SocketException) {
          _errorMessage =
              "No internet connection. Please try again when you're online.";
        } else if (e is http.ClientException) {
          _errorMessage = "Connection problem. Please try again later.";
        } else if (e is FormatException) {
          _errorMessage = "Unexpected response from server. Please try again.";
        } else {
          final message = e.toString();
          _errorMessage =
              message.contains('Exception:')
                  ? message.split('Exception:')[1].trim()
                  : "An unexpected error occurred: $message";
        }
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _handleSocialSignIn(Future<bool> Function() signInAction) async {
    setState(() {
      _errorMessage = null;
      _isLoading = true;
    });

    try {
      final success = await signInAction();

      if (!success && mounted) {
        final error = ref.read(authServiceProvider).errorMessage;
        setState(() {
          _errorMessage = error ?? 'Social sign in failed. Please try again.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'An unexpected error occurred during sign-in. Please try again.';
      });
      logger.e('Social registration error: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _signInWithGoogle() async {
    await _handleSocialSignIn(
      () => ref.read(authServiceProvider.notifier).signInWithGoogle(),
    );
  }

  Future<void> _signInWithApple() async {
    await _handleSocialSignIn(
      () => ref.read(authServiceProvider.notifier).signInWithApple(),
    );
  }

  bool get _isAppleSignInSupported {
    return kIsWeb ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authServiceProvider);

    if (authState.isAuthenticated) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (authState.pendingRegistrationFee) {
          GoRouter.of(context).go('/registration-fee');
        } else {
          GoRouter.of(context).goNamed('home');
        }
      });
    }

    // Input decoration theme to be applied consistently
    final inputDecoration = InputDecoration(
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.50),
      labelStyle: const TextStyle(color: _warmBrown),
      hintStyle: TextStyle(color: _warmBrown.withValues(alpha: 0.50)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: _warmGold.withValues(alpha: 0.50)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _warmBrown, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Theme.of(context).colorScheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.error,
          width: 1.5,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
    );

    return Scaffold(
      backgroundColor: _warmCream,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          // ── Background Pattern ──
          Positioned.fill(
            child: Image.asset(
              'assets/images/ethiopian_pattern_bg.jpg',
              fit: BoxFit.cover,
              alignment: Alignment.center,
            ),
          ),
          // ── Warm Veil Gradient ──
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    _warmCream.withValues(alpha: 0.72),
                    _warmCream.withValues(alpha: 0.30),
                    _warmCream.withValues(alpha: 0.55),
                    _warmCream.withValues(alpha: 0.88),
                  ],
                  stops: const [0.0, 0.25, 0.60, 1.0],
                ),
              ),
            ),
          ),

          // ── Foreground Content ──
          SafeArea(
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24.0),
              child: Column(
                children: [
                  // Brand logo floating above the card
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24.0),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.70),
                          boxShadow: [
                            BoxShadow(
                              color: _warmBrown.withValues(alpha: 0.1),
                              blurRadius: 16,
                            ),
                          ],
                        ),
                        child: AppLogo(height: 54),
                      ),
                    ),
                  ),

                  // Glassmorphic Card spanning 100% width
                  ClipRRect(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(36),
                      topRight: Radius.circular(36),
                    ),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28.0,
                          vertical: 32.0,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.72),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(36),
                            topRight: Radius.circular(36),
                          ),
                          border: Border.all(
                            color: _warmGold.withValues(alpha: 0.30),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: _warmBrown.withValues(alpha: 0.12),
                              blurRadius: 32,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Form(
                          key: _formKey,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Join Zemen',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: _warmBrown,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  height: 1.1,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Create your account to continue',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: _warmBrown.withValues(alpha: 0.72),
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                              const SizedBox(height: 32),

                              // Name Field
                              TextFormField(
                                controller: _nameController,
                                focusNode: _nameFocusNode,
                                style: const TextStyle(
                                  color: _warmBrown,
                                  fontWeight: FontWeight.w500,
                                ),
                                decoration: inputDecoration.copyWith(
                                  hintText: 'Full Name',
                                  prefixIcon: Icon(
                                    Icons.person_outline,
                                    color: _warmBrown.withValues(alpha: 0.70),
                                  ),
                                ),
                                keyboardType: TextInputType.name,
                                textInputAction: TextInputAction.next,
                                onFieldSubmitted: (_) {
                                  FocusScope.of(context).requestFocus(_emailFocusNode);
                                },
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Please enter your name';
                                  }
                                  if (value.length < 2) {
                                    return 'Name must be at least 2 characters';
                                  }
                                  if (value.length > 100) {
                                    return 'Name is too long (max 100 characters)';
                                  }
                                  if (!RegExp(
                                    r"^[a-zA-Z\s'-]+$",
                                  ).hasMatch(value)) {
                                    return 'Name can only contain letters, spaces, hyphens, and apostrophes';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),

                              // Email Field
                              TextFormField(
                                controller: _emailController,
                                focusNode: _emailFocusNode,
                                style: const TextStyle(
                                  color: _warmBrown,
                                  fontWeight: FontWeight.w500,
                                ),
                                decoration: inputDecoration.copyWith(
                                  hintText: 'Email Address',
                                  prefixIcon: Icon(
                                    Icons.email_outlined,
                                    color: _warmBrown.withValues(alpha: 0.70),
                                  ),
                                ),
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                onFieldSubmitted: (_) {
                                  FocusScope.of(context).requestFocus(_passwordFocusNode);
                                },
                                validator:
                                    (value) =>
                                        SecurityService.validateEmail(value),
                              ),
                              const SizedBox(height: 16),

                              // Password Field
                              TextFormField(
                                controller: _passwordController,
                                focusNode: _passwordFocusNode,
                                style: const TextStyle(
                                  color: _warmBrown,
                                  fontWeight: FontWeight.w500,
                                ),
                                decoration: inputDecoration.copyWith(
                                  hintText: 'Password',
                                  prefixIcon: Icon(
                                    Icons.lock_outline,
                                    color: _warmBrown.withValues(alpha: 0.70),
                                  ),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility
                                          : Icons.visibility_off,
                                      color: _warmBrown.withValues(alpha: 0.70),
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _obscurePassword = !_obscurePassword;
                                      });
                                    },
                                  ),
                                ),
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.next,
                                onFieldSubmitted: (_) {
                                  FocusScope.of(context).requestFocus(_confirmPasswordFocusNode);
                                },
                                validator:
                                    (value) =>
                                        SecurityService.validatePassword(value),
                              ),
                              const SizedBox(height: 16),

                              // Confirm Password Field
                              TextFormField(
                                controller: _confirmPasswordController,
                                focusNode: _confirmPasswordFocusNode,
                                style: const TextStyle(
                                  color: _warmBrown,
                                  fontWeight: FontWeight.w500,
                                ),
                                decoration: inputDecoration.copyWith(
                                  hintText: 'Confirm Password',
                                  prefixIcon: Icon(
                                    Icons.lock_reset,
                                    color: _warmBrown.withValues(alpha: 0.70),
                                  ),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscureConfirmPassword
                                          ? Icons.visibility
                                          : Icons.visibility_off,
                                      color: _warmBrown.withValues(alpha: 0.70),
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _obscureConfirmPassword =
                                            !_obscureConfirmPassword;
                                      });
                                    },
                                  ),
                                ),
                                obscureText: _obscureConfirmPassword,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) {
                                  _register();
                                },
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
                              const SizedBox(height: 32),

                              // Register Button
                              SizedBox(
                                height: 52,
                                child:
                                    _isLoading || authState.isLoading
                                        ? Center(
                                          child: CircularProgressIndicator(
                                            color: _warmBrown,
                                          ),
                                        )
                                        : DecoratedBox(
                                          decoration: BoxDecoration(
                                            gradient: const LinearGradient(
                                              colors: [_warmGold, _warmBrown],
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: _warmGold.withValues(
                                                  alpha: 0.40,
                                                ),
                                                blurRadius: 16,
                                                offset: const Offset(0, 6),
                                              ),
                                            ],
                                          ),
                                          child: ElevatedButton(
                                            onPressed: _register,
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  Colors.transparent,
                                              shadowColor: Colors.transparent,
                                              foregroundColor: Colors.white,
                                              elevation: 0,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(16),
                                              ),
                                            ),
                                            child: const Text(
                                              'Join',
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                          ),
                                        ),
                              ),

                              // Error Message
                              if (_errorMessage != null ||
                                  authState.errorMessage != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 16),
                                  child: Text(
                                    _errorMessage ??
                                        authState.errorMessage ??
                                        '',
                                    style: TextStyle(
                                      color:
                                          Theme.of(context).colorScheme.error,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              const SizedBox(height: 24),

                              // Divider
                              Row(
                                children: [
                                  Expanded(
                                    child: Container(
                                      height: 1,
                                      color: _warmGold.withValues(alpha: 0.3),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                    child: Text(
                                      'or continue with',
                                      style: TextStyle(
                                        color: _warmBrown.withValues(
                                          alpha: 0.70,
                                        ),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Container(
                                      height: 1,
                                      color: _warmGold.withValues(alpha: 0.3),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 24),

                              SocialSignInButtons(
                                isBusy: _isLoading || authState.isLoading,
                                showAppleButton: _isAppleSignInSupported,
                                onGooglePressed: _signInWithGoogle,
                                onApplePressed: _signInWithApple,
                              ),
                              const SizedBox(height: 12),

                              // Login Link
                              Center(
                                child: TextButton(
                                  onPressed:
                                      () =>
                                          GoRouter.of(context).goNamed('login'),
                                  style: TextButton.styleFrom(
                                    foregroundColor: _warmBrown,
                                  ),
                                  child: RichText(
                                    text: TextSpan(
                                      text: "Already have an account? ",
                                      style: TextStyle(
                                        color: _warmBrown.withValues(
                                          alpha: 0.70,
                                        ),
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      children: [
                                        TextSpan(
                                          text: "Sign In",
                                          style: const TextStyle(
                                            color: _warmBrown,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _nameFocusNode.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    _confirmPasswordFocusNode.dispose();
    super.dispose();
  }
}
