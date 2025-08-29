# Contributing to Zemen Flutter App

Thank you for your interest in contributing to the Zemen e-commerce Flutter application! This guide will help you get started with contributing effectively, especially when using GitHub Copilot.

## 🚀 Quick Start

1. **Fork the repository**
2. **Clone your fork**: `git clone https://github.com/yourusername/zemen-flutter.git`
3. **Set up the development environment** (see [Development Setup](#development-setup))
4. **Create a feature branch**: `git checkout -b feature/your-feature-name`
5. **Make your changes** following our [coding standards](#coding-standards)
6. **Test your changes** thoroughly
7. **Submit a pull request**

## 📋 Table of Contents

- [Development Setup](#development-setup)
- [Project Architecture](#project-architecture)
- [Coding Standards](#coding-standards)
- [GitHub Copilot Best Practices](#github-copilot-best-practices)
- [Testing Guidelines](#testing-guidelines)
- [Submitting Changes](#submitting-changes)
- [Code Review Process](#code-review-process)
- [Getting Help](#getting-help)

## 🛠️ Development Setup

### Prerequisites

- **Flutter SDK**: 3.7.0 or higher
- **Dart SDK**: 3.0.0 or higher
- **Android Studio** or **VS Code** with Flutter extensions
- **Git**: Latest version
- **Node.js**: For web development (optional)

### Environment Setup

```bash
# Clone the repository
git clone https://github.com/SamMDash/zemen-flutter.git
cd zemen-flutter

# Install Flutter dependencies
flutter pub get

# Generate code (for models, providers, etc.)
flutter packages pub run build_runner build

# Verify setup
flutter doctor
flutter analyze
flutter test
```

### Firebase Setup (Required for Authentication)

1. Create a Firebase project at [Firebase Console](https://console.firebase.google.com)
2. Enable Authentication with Google Sign-in
3. Add your platform-specific configuration files:
   - Android: `android/app/google-services.json`
   - iOS: `ios/Runner/GoogleService-Info.plist`
   - Web: Update `web/index.html` with Firebase config

### VS Code Setup (Recommended for Copilot)

Install the recommended extensions from `.vscode/extensions.json`:
- GitHub Copilot & Copilot Chat
- Dart & Flutter extensions
- Additional productivity extensions

## 🏗️ Project Architecture

### Directory Structure

```
lib/
├── app/                 # App configuration (routing, theme)
├── core/               # Core utilities and shared logic
│   ├── design/         # Design system (colors, typography)
│   ├── network/        # API configuration
│   ├── storage/        # Local storage utilities
│   └── utils/          # Helper utilities
├── features/           # Feature modules (domain-driven)
│   ├── auth/          # Authentication
│   ├── cart/          # Shopping cart
│   ├── products/      # Product management
│   ├── orders/        # Order tracking
│   └── profile/       # User profile
└── shared/            # Shared widgets and providers
    ├── models/        # Data models
    ├── providers/     # Global state providers
    └── widgets/       # Reusable UI components
```

### Key Patterns

#### State Management (Riverpod)
```dart
// Provider definition
final featureProvider = StateNotifierProvider<FeatureNotifier, FeatureState>((ref) {
  return FeatureNotifier();
});

// State class (immutable)
class FeatureState {
  final List<Item> items;
  final bool isLoading;
  final String? error;
  
  const FeatureState({
    this.items = const [],
    this.isLoading = false,
    this.error,
  });
  
  FeatureState copyWith({...}) => FeatureState(...);
}

// StateNotifier implementation
class FeatureNotifier extends StateNotifier<FeatureState> {
  FeatureNotifier() : super(const FeatureState());
  
  Future<void> performAction() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      // Perform action
      state = state.copyWith(isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}
```

#### API Service Pattern
```dart
class FeatureService {
  static const String _baseUrl = ApiConfig.baseUrl;
  
  static Future<List<Item>> fetchItems() async {
    final token = await TokenStorage.getToken();
    final response = await http.get(
      Uri.parse('$_baseUrl/items'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );
    
    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);
      return data.map((item) => Item.fromJson(item)).toList();
    } else {
      throw Exception('Failed to fetch items');
    }
  }
}
```

## 📝 Coding Standards

### Dart Style Guide

Follow the [Effective Dart](https://dart.dev/guides/language/effective-dart) guidelines:

- **Naming**: Use `camelCase` for variables/functions, `PascalCase` for classes
- **Files**: Use `snake_case` for file names
- **Formatting**: Run `dart format` before committing
- **Analysis**: Ensure `flutter analyze` passes without warnings

### Code Organization

1. **Imports**: Organize imports with Dart, Flutter, packages, then local imports
2. **File Structure**: Public members first, private members last
3. **Comments**: Use `///` for public API documentation, `//` for inline comments
4. **Constants**: Define constants at the top of the file or in separate files

### Widget Guidelines

```dart
// ✅ Good: Const constructor, clear naming
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    this.onTap,
  });

  final Product product;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            // Widget content
          ],
        ),
      ),
    );
  }
}
```

## 🤖 GitHub Copilot Best Practices

### Getting Better Suggestions

1. **Write Descriptive Comments**
   ```dart
   // Fetch user orders with pagination, handle offline state,
   // and sync with local storage for offline access
   Future<List<Order>> fetchUserOrders(int page) async {
     // Copilot will provide better implementation
   }
   ```

2. **Keep Context Files Open**
   - `lib/core/design/app_design_system.dart` for UI consistency
   - Relevant model files from `lib/shared/models/`
   - Similar provider files for patterns

3. **Use Consistent Patterns**
   - Follow existing patterns in the codebase
   - Copilot learns from repetition and consistency

### Effective Prompting

```dart
// Instead of: "Create a button"
// Write: "Create a primary action button following Material Design 3 
// patterns with loading state support and proper accessibility"
Widget buildPrimaryButton() {
  // Copilot will generate better code
}
```

### Code Review with Copilot

- Use Copilot Chat to explain complex code sections
- Ask Copilot to review your code for potential improvements
- Use Copilot for generating test cases

## 🧪 Testing Guidelines

### Testing Strategy

1. **Unit Tests**: Business logic and data transformations
2. **Widget Tests**: UI components and user interactions
3. **Integration Tests**: End-to-end user flows

### Test Structure

```dart
// Unit test example
void main() {
  group('CartNotifier', () {
    late CartNotifier notifier;
    
    setUp(() {
      notifier = CartNotifier();
    });
    
    test('should add item to cart', () {
      // Arrange
      const item = CartItem(id: '1', productId: 'p1', quantity: 1);
      
      // Act
      notifier.addItem(item);
      
      // Assert
      expect(notifier.state.items, contains(item));
    });
  });
}
```

### Coverage Requirements

- **Minimum Coverage**: 80% for new features
- **Critical Paths**: 95% coverage for authentication and payment flows
- **Run Tests**: Use `flutter test --coverage` for coverage reports

## 📤 Submitting Changes

### Before Submitting

1. **Code Quality Checklist**
   ```bash
   flutter analyze                    # No warnings
   dart format lib test              # Proper formatting
   flutter test                      # All tests pass
   flutter test --coverage          # Verify coverage
   ```

2. **Manual Testing**
   - Test on at least one platform (Android/iOS/Web)
   - Verify existing functionality still works
   - Test edge cases and error scenarios

### Commit Guidelines

Use [Conventional Commits](https://www.conventionalcommits.org/) format:

```
feat: add user wishlist functionality
fix: resolve cart item quantity update issue
docs: update API documentation
style: format code according to style guide
refactor: restructure product service layer
test: add unit tests for cart functionality
chore: update dependencies
```

### Pull Request Process

1. **Create PR** using the provided template
2. **Fill out all sections** of the PR template
3. **Link related issues** using `Fixes #issue-number`
4. **Request review** from relevant maintainers
5. **Address feedback** and update your PR

## 👀 Code Review Process

### As a Reviewer

- **Check functionality**: Does the code work as intended?
- **Review tests**: Are there sufficient tests?
- **Verify patterns**: Does it follow established patterns?
- **Consider performance**: Any performance implications?
- **Check documentation**: Is code properly documented?

### As a Contributor

- **Respond promptly** to review feedback
- **Ask questions** if feedback is unclear
- **Make requested changes** or discuss alternatives
- **Test changes** after addressing feedback

## 🆘 Getting Help

### Resources

- **Documentation**: Check `DEVELOPMENT.md` for detailed guides
- **Issues**: Search existing issues before creating new ones
- **Discussions**: Use GitHub Discussions for questions
- **Copilot Chat**: Use Copilot Chat for code-specific questions

### Communication Channels

- **GitHub Issues**: Bug reports and feature requests
- **GitHub Discussions**: General questions and discussions
- **Pull Request Comments**: Code-specific discussions

### Common Issues & Solutions

1. **Build Errors**: Run `flutter clean && flutter pub get`
2. **Code Generation**: Run `flutter packages pub run build_runner build --delete-conflicting-outputs`
3. **Firebase Setup**: Verify configuration files are in correct locations
4. **Dependency Conflicts**: Check `pubspec.yaml` for version constraints

## 🏷️ Labels and Project Management

### Issue Labels

- `bug`: Bug reports
- `enhancement`: Feature requests
- `documentation`: Documentation improvements
- `good first issue`: Good for newcomers
- `help wanted`: Extra attention needed
- `priority/high`: High priority issues
- `platform/android`: Platform-specific issues

### Project Boards

We use GitHub Projects to track progress:
- **Backlog**: New issues and features
- **In Progress**: Currently being worked on
- **Review**: In code review
- **Done**: Completed and merged

## 📊 Metrics and Quality

### Code Quality Metrics

- **Coverage**: >80% for new code
- **Analysis**: Zero warnings from `flutter analyze`
- **Performance**: No performance regressions
- **Bundle Size**: Monitor app size increases

### Contribution Recognition

Contributors are recognized in:
- Release notes
- README contributors section
- Annual contributor highlights

---

## 🎉 Thank You!

Every contribution, no matter how small, is valuable to the project. Whether you're fixing a typo, adding a feature, or improving documentation, you're helping make Zemen better for everyone.

**Happy coding with Copilot! 🚀**