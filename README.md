# Zemen - Flutter E-commerce App

A comprehensive e-commerce Flutter application featuring authentication, shopping cart, wishlist management, and order tracking capabilities. Built with modern Flutter practices and optimized for GitHub Copilot development.

## Features

### 🛍️ Core E-commerce Features
- **Product Catalog**: Browse products with category filtering and search
- **Shopping Cart**: Add/remove items, quantity management, persistent storage
- **Wishlist**: Save favorite items with local and server synchronization
- **Order Tracking**: Real-time order status with timeline visualization
- **User Authentication**: Google Sign-in and Firebase authentication

### 🏗️ Architecture & Development
- **State Management**: Flutter Riverpod with StateNotifier pattern
- **Offline-First**: Local storage with server synchronization
- **Responsive Design**: Multi-platform support (iOS, Android, Web, Desktop)
- **Modern UI**: Material Design 3 with custom design system
- **Testing**: Comprehensive unit and widget tests with Mockito

## Quick Start

### Prerequisites
- Flutter SDK 3.7.0+
- Dart SDK 3.0.0+
- Firebase project setup (for authentication and analytics)

### Installation
```bash
# Clone the repository
git clone https://github.com/SamMDash/zemen-flutter.git
cd zemen-flutter

# Install dependencies
flutter pub get

# Run code generation
flutter packages pub run build_runner build

# Run the app
flutter run
```

### Development Setup
```bash
# Install additional development tools
flutter pub global activate coverage
flutter pub global activate dart_code_metrics

# Run tests with coverage
flutter test --coverage
```

## Project Structure

```
lib/
├── app/                    # App configuration and routing
│   ├── router/            # Go Router configuration
│   └── theme/             # App theme and styling
├── core/                  # Core utilities and shared logic
│   ├── design/           # Design system (colors, typography, spacing)
│   ├── network/          # API configuration and interceptors
│   ├── storage/          # Local storage utilities
│   └── utils/            # Helper utilities and extensions
├── features/              # Feature modules (domain-driven design)
│   ├── auth/             # Authentication (login, signup, profile)
│   ├── cart/             # Shopping cart management
│   ├── orders/           # Order tracking and history
│   ├── products/         # Product browsing and details
│   └── wishlist/         # Wishlist functionality
├── shared/               # Shared widgets and providers
│   ├── models/          # Data models and DTOs
│   ├── providers/       # Global state providers
│   └── widgets/         # Reusable UI components
└── main.dart             # App entry point
```

## State Management

This project uses **Flutter Riverpod** with the StateNotifier pattern for predictable state management:

```dart
// Example Provider
final cartProvider = StateNotifierProvider<CartNotifier, CartState>((ref) {
  return CartNotifier();
});

// Example State Class
class CartState {
  final List<CartItem> items;
  final bool isLoading;
  final String? error;

  const CartState({
    this.items = const [],
    this.isLoading = false,
    this.error,
  });

  CartState copyWith({...}) => CartState(...);
}
```

## Development Guidelines

### Code Style
- Follow [Effective Dart](https://dart.dev/guides/language/effective-dart) guidelines
- Use `flutter analyze` and `dart format` for code quality
- Maintain consistent file naming: `snake_case.dart`
- Class names: `PascalCase`
- Variables/functions: `camelCase`

### Architecture Patterns
- **Feature-first**: Organize code by features rather than layers
- **Dependency Injection**: Use Riverpod for dependency management
- **Repository Pattern**: Abstract data sources behind repositories
- **State Pattern**: Immutable state classes with copyWith methods

### Testing Strategy
- **Unit Tests**: Business logic and data transformations
- **Widget Tests**: UI components and user interactions
- **Integration Tests**: End-to-end user flows
- **Golden Tests**: Visual regression testing

## Contributing

### Development Workflow
1. Create a feature branch: `git checkout -b feature/amazing-feature`
2. Make changes following the coding guidelines
3. Run tests: `flutter test`
4. Run analysis: `flutter analyze`
5. Commit with conventional commits: `feat: add amazing feature`
6. Push and create a pull request

### GitHub Copilot Optimization
This repository is optimized for GitHub Copilot development:
- `.copilotignore`: Excludes build artifacts and generated files
- `.copilot-instructions.md`: Comprehensive context for AI assistance
- Enhanced VS Code settings for optimal Copilot integration
- Inline documentation and code comments for better context

## Deployment

### Build Commands
```bash
# Android APK
flutter build apk --release

# iOS (requires macOS)
flutter build ios --release

# Web
flutter build web --release

# Desktop (Windows)
flutter build windows --release
```

### Environment Configuration
- Development: `flutter run --dart-define=ENV=dev`
- Production: `flutter run --dart-define=ENV=prod`

## Performance Considerations

- **Image Optimization**: Uses `cached_network_image` with compression
- **Lazy Loading**: Implements pagination for large lists
- **State Optimization**: Selective rebuilds with Riverpod selectors
- **Bundle Size**: Tree-shaking and minification in release builds

## Monitoring & Analytics

- **Firebase Analytics**: User behavior tracking
- **Firebase Crashlytics**: Crash reporting
- **Custom Logging**: Structured logging with configurable levels

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Support

For questions, issues, or contributions, please:
- Open an issue on GitHub
- Follow the contributing guidelines
- Check existing documentation and code examples

---

**Built with 💙 using Flutter and optimized for GitHub Copilot development**
