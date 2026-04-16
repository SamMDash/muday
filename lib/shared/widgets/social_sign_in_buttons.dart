import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

class SocialSignInButtons extends StatelessWidget {
  final bool isBusy;
  final bool showAppleButton;
  final Future<void> Function() onGooglePressed;
  final Future<void> Function() onApplePressed;

  const SocialSignInButtons({
    super.key,
    required this.isBusy,
    required this.showAppleButton,
    required this.onGooglePressed,
    required this.onApplePressed,
  });

  @override
  Widget build(BuildContext context) {
    final appleButton =
        showAppleButton
            ? Column(
              children: [
                const SizedBox(height: 12),
                SizedBox(
                  height: 52,
                  child: SignInWithAppleButton(
                    onPressed:
                        isBusy ? () {} : () => unawaited(onApplePressed()),
                    style: SignInWithAppleButtonStyle.black,
                    borderRadius: BorderRadius.circular(16),
                    text: 'Continue with Apple',
                  ),
                ),
              ],
            )
            : const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 52,
          child: FilledButton.icon(
            onPressed: isBusy ? null : () => unawaited(onGooglePressed()),
            icon: Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Text(
                'G',
                style: TextStyle(
                  color: Color(0xFF4285F4),
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ),
            label: Text(isBusy ? 'Signing in...' : 'Continue with Google'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF4285F4),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
        appleButton,
      ],
    );
  }
}
