// Placeholder for Onboarding Screen
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Onboarding')),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('Onboarding Screen Placeholder'),
          SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              context.go('/');
            },
            child: Text('Skip to App'),
          ),
        ],
      ),
    );
  }
}
