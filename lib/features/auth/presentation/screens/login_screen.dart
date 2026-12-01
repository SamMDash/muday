import 'dart:async';
import 'dart:io' show SocketException;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';

import '../../services/auth_service.dart';
import 'package:zemen/shared/widgets/social_sign_in_buttons.dart';
import 'package:zemen/core/services/security/security_service.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/web/web_layout_utils.dart';

final logger = Logger();

class LoginScreen extends ConsumerStatefulWidget {
  final String? initialEmail;

  const LoginScreen({super.key, this.initialEmail});

  @override
  LoginScreenState createState() => LoginScreenState();
}

class LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  // Marketplace palette (theme-aware design tokens)
  static Color get _warmCream => AppDesignSystem.surfaceVariant;
  static Color get _warmGold => AppDesignSystem.primary;
  static Color get _warmBrown => AppDesignSystem.heading;

  @override
  void initState() {
    super.initState();
    if (widget.initialEmail != null) {
      _emailController.text = widget.initialEmail!;
    }
  }

  Future<void> _login() async {
    setState(() {
      _errorMessage = null;
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final success = await ref
          .read(authServiceProvider.notifier)
          .login(
            email: _emailController.text,
            password: _passwordController.text,
          );

      if (!success && mounted) {
        final error = ref.read(authServiceProvider).errorMessage;
        setState(() {
          _errorMessage =
              error ??
              "Login failed. Please check your credentials and try again.";
        });
      }
    } catch (e) {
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
      logger.e('Social login error: $e');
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

    if (authState.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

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
      labelStyle: TextStyle(color: _warmBrown),
      hintStyle: TextStyle(color: _warmBrown.withValues(alpha: 0.50)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: _warmGold.withValues(alpha: 0.50)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: _warmBrown, width: 1.5),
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
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 24.0, left: 16.0, right: 16.0),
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
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'MUDAY',
                                  style: TextStyle(
                                    color: _warmBrown,
                                    fontFamily: 'serif',
                                    fontSize: 30,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 4.5,
                                    height: 0.95,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  'ROOTED IN CULTURE, WORN WITH PRIDE',
                                  style: TextStyle(
                                    color: _warmGold,
                                    fontSize: 8,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 1.1,
                                    height: 1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Glassmorphic Card
                      ClipRRect(
                        borderRadius: WebLayout.isDesktopWeb(context)
                            ? BorderRadius.circular(28)
                            : const BorderRadius.only(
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
                              borderRadius: WebLayout.isDesktopWeb(context)
                                  ? BorderRadius.circular(28)
                                  : const BorderRadius.only(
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
                                'Welcome Back',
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
                                'Sign in to your MUDAY account',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: _warmBrown.withValues(alpha: 0.72),
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                              const SizedBox(height: 32),

                              // Email Field
                              TextFormField(
                                controller: _emailController,
                                focusNode: _emailFocusNode,
                                style: TextStyle(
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
                                style: TextStyle(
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
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) {
                                  _login();
                                },
                                validator:
                                    (value) =>
                                        SecurityService.validatePassword(value),
                              ),
                              const SizedBox(height: 32),

                              // Login Button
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
                                            gradient: LinearGradient(
                                              colors: [
                                                AppDesignSystem.primary,
                                                AppDesignSystem
                                                    .primaryPressed,
                                              ],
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
                                            onPressed: _login,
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
                                              'Sign In',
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
                                      "New to MUDAY?",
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
                              const SizedBox(height: 24),

                              // Register as Buyer Button
                              SizedBox(
                                height: 52,
                                child: OutlinedButton(
                                  onPressed: () {
                                    GoRouter.of(context).goNamed('register');
                                  },
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: _warmBrown,
                                    side: BorderSide(
                                      color: _warmGold.withValues(alpha: 0.60),
                                      width: 1.5,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  child: const Text(
                                    'Create an Account',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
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
        ),
      ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }
}
