# Zemen Flutter E-commerce App

An e-commerce Flutter application with authentication, cart, wishlist, and order tracking features, optimized for GitHub Copilot development.

## ✨ GitHub Copilot Optimized Development

This project is configured for maximum productivity with GitHub Copilot:

- **VS Code Extensions**: Pre-configured with Flutter, Dart, and Copilot extensions
- **Development Environment**: Ready-to-use devcontainer with all necessary tools
- **Code Formatting**: Automatic formatting and linting on save
- **CI/CD Pipeline**: Flutter-optimized GitHub Actions workflow

### Recommended Development Setup

1. **Install Recommended Extensions** (VS Code will prompt automatically):
   - GitHub Copilot & Copilot Chat
   - Flutter & Dart extensions
   - Flutter snippets and productivity tools

2. **Use Dev Container** (optional):
   ```bash
   # Open in VS Code and select "Reopen in Container"
   # All dependencies will be automatically installed
   ```

3. **Enable Copilot Features**:
   - Inline suggestions are pre-enabled
   - Use `Ctrl+I` (Cmd+I on Mac) for inline chat
   - Use `Ctrl+Shift+P` → "GitHub Copilot: Open Chat" for detailed assistance

## Getting Started

### Prerequisites

- Flutter SDK (latest stable version)
- Dart SDK ^3.5.0
- Android Studio / VS Code with Flutter extensions

### Installation

1. Clone the repository:
   ```bash
   git clone https://github.com/SamMDash/zemen-flutter.git
   cd zemen-flutter
   ```

2. Install dependencies:
   ```bash
   flutter pub get
   ```

3. Run the app:
   ```bash
   flutter run
   ```

### Available Scripts

- `flutter test` - Run unit and widget tests
- `flutter analyze` - Analyze code for issues
- `dart format .` - Format code according to Dart style guide
- `flutter build apk` - Build APK for Android
- `flutter build ios` - Build for iOS (macOS only)

## Project Structure

```
lib/
├── core/           # Core functionality and services
├── features/       # Feature-based architecture
├── app/           # App configuration
└── main.dart      # Entry point
```

## Contributing

This project uses automated workflows and is optimized for Copilot-assisted development. The CI/CD pipeline automatically runs tests, analysis, and formatting checks on every pull request.

## Resources

- [Flutter Documentation](https://docs.flutter.dev/)
- [Dart Language Guide](https://dart.dev/guides)
- [GitHub Copilot Documentation](https://docs.github.com/en/copilot)
