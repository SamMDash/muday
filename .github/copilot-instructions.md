## AI Agent Instructions — Zemen (concise)

Purpose: get an AI coding agent productive fast. Keep edits small, precise, and repository-aware.

**Project snapshot**
- Flutter app with feature-first, clean architecture: `lib/features/*`, `lib/core/*`, `lib/shared/*`.
- Key stacks: Riverpod, GoRouter, Firebase, Stripe. Docker used for full dev stack.

**Critical editing rules (must follow)**
- Make only small, atomic edits (<= 100 lines). Prefer updating existing files over creating new ones.
- Run `flutter analyze lib/shared/ --fatal-infos` before/after changes.
- Preserve `AppDesignSystem` usage (see `lib/core/design/app_design_system.dart`).
- Replace `DesignSystem` if encountered; use `AppDesignSystem` APIs.

**Where to look first (examples)**
- Auth: `lib/features/auth/services/auth_service.dart` (auth provider patterns).
- Routing: `main.dart` + GoRouter route definitions.
- Shared navigation helper: `lib/shared/services/navigation_service.dart`.
- Tests: `test/` and `integration_test/user_flow_test.dart` (tests often need `TestWidgetsFlutterBinding.ensureInitialized()`).

**Build / test / run commands**
- Static analysis: `flutter analyze lib/shared/ --fatal-infos` (VS Code task provided).
- Unit tests: `flutter test` (ensure test bindings are initialized).
- Local run (dev container): use `scripts/run.sh` / `scripts/build.sh` or Docker compose (`docker-compose.yml`).

**Repository conventions**
- Feature module layout: `data/`, `presentation/`, `services/`, `utils/` under each feature.
- State via Riverpod: prefer `Provider`/`StateNotifierProvider` and `ref.watch()` in `ConsumerWidget`.
- No `print()` in production code — use the project's `Logger`/`LoggerConfig`.
- Step edits: list intended files & rationale in a short PR body.

**Integration & infra notes**
- Firebase initialized in `main.dart` — be careful changing boot sequence.
- Payment flow uses Stripe; routes live under `features/checkout` and `/checkout/*` paths.
- Docker and `scripts/` orchestrate the full stack; use `--profile with-database` or `with-redis` for DB/Redis in compose.

**When you must change tests or CI**
- If tests fail due to missing bindings, add `TestWidgetsFlutterBinding.ensureInitialized()` at test top.
- Do not modify CI workflows unless explicitly asked; document changes in PR.

**Safety & scope**
- Do not attempt large refactors across many files in one patch. Break into sequenced PRs.
- If a fix requires updating many packages or major refactors, create an RFC issue and request human approval.

If anything above is unclear or you want the more verbose original doc re-included, say which sections to expand.

Last updated: Nov 2025
# AI Agent Instructions for Zemen Flutter E-commerce App

## 🎯 Project Identity & Context

**Zemen** is a production-grade Flutter e-commerce application featuring:
- **Architecture**: Clean architecture with feature-based organization
- **Scale**: Enterprise-level with 130+ packages and comprehensive Docker infrastructure  
- **Stack**: Flutter + Riverpod + GoRouter + Firebase + Stripe
- **Platform**: Cross-platform (iOS, Android, Web) with responsive Material 3 design

## 📋 Development Workflow & Editing Policy

### Code Modification Protocol
**CRITICAL**: Always edit step-by-step in small, atomic chunks to prevent errors:

1. **Analyze existing files FIRST** - Always examine what similar files already exist before creating new ones
2. **Update existing files** - Modify or rename existing files instead of creating duplicates
3. **Break down** modifications into manageable pieces (max 50-100 lines per edit)
4. **Apply sequentially** - one logical change at a time
5. **Validate** each change before proceeding
6. **Document** the purpose and impact of each modification
7. **Wait for confirmation** before continuing to next chunk

**NEVER create new files when existing similar files can be updated or renamed!**

### Pre-Edit Requirements
**Before making ANY changes**:
1. Run code quality checks: `flutter analyze lib/shared/ --fatal-infos`
2. Understand the feature's domain and existing patterns
3. Identify all affected files and dependencies
4. Review existing tests and documentation

## 🏗️ Architecture Deep Dive

### Project Structure (Feature-First)
```
lib/
├── app/                    # App-level config & theming
├── core/                   # Infrastructure & base services
│   ├── design/            # AppDesignSystem (central design tokens)
│   ├── services/          # API, cache, database services
│   ├── constants/         # App-wide constants
│   └── config/           # Environment & logging config
├── features/              # Domain-driven feature modules
│   ├── auth/             # Authentication (login, register, auth_service.dart)
│   ├── products/         # Product catalog & management
│   ├── cart/             # Shopping cart functionality
│   ├── orders/           # Order processing & history
│   ├── checkout/         # Payment flow (Stripe integration)
│   ├── profile/          # User profile & settings
│   ├── admin/            # Admin dashboard & management
│   └── shell/            # Main navigation shell (TabsScreen)
└── shared/               # Cross-cutting concerns
    ├── models/           # Shared data models
    ├── services/         # Shared services (navigation_service.dart)
    └── widgets/          # Reusable UI components
```

### Feature Module Pattern
Each feature follows this structure:
```
feature/
├── data/                 # Models, repositories, data sources
├── presentation/         # Screens, widgets, providers (Riverpod)
├── services/            # Feature-specific business logic
└── utils/               # Feature utilities and helpers
```

## 🔧 Technical Implementation Guide

### State Management Architecture
- **Primary**: Riverpod with Provider for dependency injection
- **Auth State**: Managed via `authServiceProvider` in `lib/features/auth/services/auth_service.dart`
- **Navigation**: GoRouter with type-safe routing defined in `main.dart`
- **Pattern**: Use ConsumerWidget/StatefulWidget with ref.watch() for reactive updates

```dart
// State management pattern example
class ExampleScreen extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authServiceProvider);
    final exampleState = ref.watch(exampleProvider);
    
    return Scaffold(/* ... */);
  }
}
```

### Design System Implementation  
**CRITICAL**: Use `AppDesignSystem` exclusively - NOT the deprecated `DesignSystem`

```dart
// Location: lib/core/design/app_design_system.dart
// Usage patterns:
Color.primary                    // Main brand color (black)
AppDesignSystem.spacing.small    // 4px grid system
AppDesignSystem.typography.bodyLarge  // Inter font variants
AppDesignSystem.lightTheme       // Material 3 theme
```

**Design Principles**:
- **Colors**: Monochromatic black/white with semantic variants (success, warning, error, info)
- **Typography**: Inter font via GoogleFonts with comprehensive fallbacks
- **Spacing**: 4px grid system for consistent layout
- **Responsive**: Built-in breakpoints for mobile/tablet/desktop

### API & Service Architecture

#### Core Services Pattern
```dart
// API Service (lib/core/services/api/api_service.dart)
final apiServiceProvider = Provider<ApiService>((ref) => ApiService());

// Navigation Service (lib/shared/services/navigation_service.dart)  
// Handles hierarchical category navigation with server-first + fallback caching
```

#### Firebase Integration Stack
- **Authentication**: Firebase Auth with email/password + Google Sign-In
- **Analytics**: Firebase Analytics with event tracking
- **Messaging**: Push notifications via Firebase Messaging
- **Crashlytics**: Error reporting and crash analytics
- **Configuration**: Initialized in `main.dart` with error handling

#### Payment Processing
- **Stripe Integration**: Full payment flow implementation
- **Checkout Flow**: `/checkout/shipping` → `/payment` → `/review` → `/success`
- **Security**: PCI-compliant handling via Stripe SDK

### Router Configuration & Navigation
Routes defined in `main.dart` using GoRouter with these key patterns:

```dart
// Product routes
'/product/:id' → ProductDetailScreen(productId: id)
'/products/:type' → ProductListScreen (new-arrivals, flash-sales, etc.)

// Checkout flow  
'/checkout/shipping' → ShippingAddressScreen
'/checkout/payment' → PaymentMethodScreen  
'/checkout/review' → OrderReviewScreen
'/checkout/success' → OrderSuccessScreen

// Admin routes
'/admin/dashboard' → AdminDashboard
'/manage/products' → ManageProductsScreen
'/add-product' → AddProductScreen

// User routes
'/profile' → ProfileScreen
'/settings' → SettingsScreen
'/orders' → OrderHistoryScreen
```

### Database & Caching Strategy
- **Local Database**: SQLite via sqflite for offline functionality
- **Caching**: Multi-layer caching (memory + disk + database)
- **API Caching**: 1-hour expiration for product data
- **Performance**: Lazy loading with pagination (defaultPageSize: 10)

## 🐳 Docker Development Environment

**CRITICAL**: This project requires Docker for full functionality

### Essential Commands (PowerShell)
```powershell
# Development workflow
.\scripts\build.sh && .\scripts\run.sh

# Container management  
.\scripts\logs.sh      # View container logs
.\scripts\stop.sh      # Stop all services
.\scripts\restart.sh   # Restart services

# Production deployment
docker-compose -f docker-compose.prod.yml up -d
```

### Multi-Service Architecture
- **Profiles**: Use `--profile with-database` and `--profile with-redis` for full stack
- **Services**: App container + PostgreSQL + Redis + Nginx + Traefik
- **Security**: Production-grade security headers and SSL termination
- **Monitoring**: Integrated logging and health checks

## ✅ Code Quality & Standards

### Mandatory Pre-Commit Checks
1. **Linting**: `flutter analyze lib/shared/ --fatal-infos` (available as VS Code task)
2. **Deprecated APIs**: Replace `withOpacity()` with `withValues()`  
3. **Design System**: Replace any `DesignSystem` references with `AppDesignSystem`
4. **Logging**: Remove `print()` statements - use proper logging via Logger

### Testing Requirements  
- **Current State**: Tests fail due to binding initialization
- **Fix Required**: Add `TestWidgetsFlutterBinding.ensureInitialized()` to all test files
- **Testing Command**: `flutter test` or use VS Code test runner
- **Web Testing**: `flutter run -d edge` for browser testing

### Development Tools Integration
- **MCP Dart SDK**: Enhanced debugging and development tools available
- **VS Code Tasks**: Pre-configured tasks for common operations
- **Integration Tests**: `integration_test/user_flow_test.dart` for E2E testing

## 🚨 Known Critical Issues (High Priority)

### 1. Code Quality Crisis (URGENT)
- **251 lint issues** - mostly deprecated API usage  
- **Impact**: Production stability and maintainability
- **Solution**: Systematic refactoring of deprecated APIs

### 2. Dependency Management (HIGH)
- **130+ outdated packages** - security and compatibility risks
- **Command**: `flutter pub upgrade --major-versions`
- **Testing**: Comprehensive testing required after upgrades

### 3. Test Suite Failures (MEDIUM)  
- **Root Cause**: Missing binding initialization
- **Fix**: Add `TestWidgetsFlutterBinding.ensureInitialized()` 
- **Impact**: CI/CD pipeline and quality assurance

### 4. Production Logging (MEDIUM)
- **Issue**: `print()` statements in production code
- **Solution**: Replace with proper Logger implementation
- **Configuration**: Use `LoggerConfig` for environment-specific logging

## 🎯 Development Priorities & Roadmap

### Phase 1: Foundation Stabilization (CRITICAL)
1. **Resolve all 251 lint issues** - focus on deprecated APIs first
2. **Update package dependencies** - test thoroughly after each major update  
3. **Fix test suite** - ensure all tests pass with proper initialization
4. **Implement proper logging** - replace print statements across codebase

### Phase 2: Feature Enhancement (HIGH)
1. **Enhanced Search** - filters, sorting, analytics integration
2. **Professional Product Management** - variants, inventory, reviews
3. **Advanced Admin Dashboard** - analytics, user management, reporting
4. **Performance Optimization** - image optimization, lazy loading, caching

### Phase 3: Business Intelligence (MEDIUM)  
1. **Analytics Dashboard** - sales metrics, user behavior, conversion funnels
2. **Inventory Management** - stock tracking, low inventory alerts
3. **Marketing Tools** - discount codes, promotional campaigns
4. **Customer Support** - in-app messaging, ticket system

## 💡 Implementation Guidelines

### When Adding New Features
1. **Follow the established feature-based architecture**
2. **Use existing patterns** from similar features (auth, products, etc.)
3. **Leverage shared services** especially `navigation_service.dart`
4. **Implement proper error handling** and loading states
5. **Add comprehensive tests** for new functionality
6. **Update documentation** including this file if architecture changes

### Code Review Checklist
- [ ] Follows feature-based organization
- [ ] Uses AppDesignSystem consistently  
- [ ] Implements proper error handling
- [ ] Includes loading and empty states
- [ ] Uses appropriate state management (Riverpod)
- [ ] Follows established routing patterns
- [ ] Includes unit/widget tests
- [ ] No print() statements in production code
- [ ] Passes all lint checks
- [ ] Compatible with Docker environment

### Performance Considerations
- **Image Loading**: Use cached_network_image with proper error handling
- **List Performance**: Implement lazy loading with pagination
- **State Management**: Use Riverpod's built-in optimization features
- **Database**: Use proper indexing and query optimization
- **Caching**: Leverage multi-layer caching strategy

---

**Last Updated**: December 2024 | **Flutter Version**: Latest Stable | **Dart Version**: Latest Stable

For questions or clarifications about this architecture, refer to the existing code patterns or consult the development team.