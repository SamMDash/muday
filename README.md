# MUDAY — Flutter Marketplace

A modern Flutter marketplace for Ethiopian fashion, lifestyle, and local commerce.

![MUDAY logo](assets/images/zemen_nova_logo.svg)

A modern Flutter e-commerce application built with clean architecture and feature-first organization.

## 🚀 Quick Start

### Prerequisites

- Flutter SDK (latest stable version)
- Dart SDK (included with Flutter)
- Android Studio / Xcode (for mobile development)
- Chrome / Edge (for web development)

### Setup

```bash
# Install dependencies
flutter pub get

# Run the application
flutter run

# For web development
flutter run -d chrome

# For mobile development
flutter run -d <device_id>
```

## 🏗️ Architecture

### Clean Architecture with Feature-First Organization
- **Feature Modules**: Domain-driven feature organization
- **State Management**: Riverpod for reactive state management
- **Routing**: GoRouter for type-safe navigation
- **Backend**: Supabase (Auth, Database, Storage)
- **Payments**: Stripe integration

## 📁 Project Structure

```
├── lib/
│   ├── app/                # App-level configuration
│   ├── core/               # Core infrastructure
│   ├── features/           # Feature modules
│   ├── shared/             # Shared components
│   └── main.dart          # Application entry point
├── assets/                 # Images, fonts, etc.
├── test/                   # Unit and widget tests
├── integration_test/       # Integration tests
└── scripts/                # Utility scripts
```

## 🎯 Available Commands

### Development

```bash
# Run the app
flutter run

# Run tests
flutter test

# Run integration tests
flutter test integration_test/

# Analyze code
flutter analyze lib/shared/ --fatal-infos

# Clean and rebuild
flutter clean && flutter pub get
```

### Build

```bash
# Build for Android
flutter build apk
flutter build appbundle

# Build for iOS
flutter build ios

# Build for Web
flutter build web

# Build for Desktop
flutter build windows
flutter build macos
flutter build linux
```


## 🔧 Troubleshooting

### Common Issues

```bash
# Clean Flutter cache
flutter clean && flutter pub get

# Update Flutter
flutter upgrade

# Fix dependencies
flutter pub upgrade --major-versions

# Clear build cache
rm -rf build/
```

## 🧪 Testing

```bash
# Run all tests
flutter test

# Run with coverage
flutter test --coverage

# Run integration tests
flutter test integration_test/

# Run specific test file
flutter test test/product_service_test.dart
```

## 📖 Resources

- [Flutter Documentation](https://docs.flutter.dev/)
- [Riverpod Documentation](https://riverpod.dev/)
- [GoRouter Documentation](https://pub.dev/packages/go_router)
- [Firebase Documentation](https://firebase.google.com/docs)

## 🏗️ Key Technologies

- **Flutter**: Cross-platform UI framework
- **Riverpod**: State management
- **GoRouter**: Declarative routing
- **Firebase**: Backend services (Auth, Analytics, Crashlytics)
- **Stripe**: Payment processing
- **Material 3**: Modern design system
