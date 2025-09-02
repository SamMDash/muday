# AI Agent Instructions for Zemen Flutter E-commerce App
[//]
## Step-by-Step Editing Policy

When making file modifications, always edit step by step—chunk by chunk—instead of applying large changes all at once. Large, simultaneous edits often introduce many errors and make debugging difficult. For every change:

- Break down modifications into small, manageable chunks.
- Apply and validate each change sequentially.
- Wait for confirmation before proceeding to the next chunk.
- Explain each step and allow review before continuing.

This approach ensures safer, more maintainable code and simplifies error resolution.

## Architecture Overview

This is a **feature-based Flutter e-commerce app** with comprehensive Docker infrastructure. The codebase follows clean architecture principles with clear separation of concerns across features.

### Core Structure
- **Features**: `lib/features/` - Domain-driven modules (auth, products, cart, orders, etc.)
- **Shared**: `lib/shared/` - Cross-cutting models, services, widgets
- **Core**: `lib/core/` - Infrastructure, utilities, and base services
- **App**: `lib/app/` - App-level configuration and theming

Each feature follows the pattern: `data/`, `presentation/` (screens, widgets, providers), `services/`, `utils/`

## Essential Development Knowledge

### State Management
- **Riverpod** + **Provider** for state management
- **GoRouter** for declarative navigation with type-safe routing
- Authentication state managed via `authServiceProvider` in `lib/features/auth/services/auth_service.dart`

### Design System
- Use `AppDesignSystem` class from `lib/core/design/app_design_system.dart` - **NOT** the deprecated `DesignSystem`
- Material 3 with custom design tokens, spacing system (4px grid), and responsive breakpoints
- Typography uses Inter font with comprehensive fallbacks via GoogleFonts
- Color scheme: Monochromatic black/white theme with semantic color variants

### Key Services & Patterns

#### Navigation Service (`lib/shared/services/navigation_service.dart`)
- Handles hierarchical product navigation (primary → secondary → tertiary categories)
- Server-first approach with fallback caching
- API endpoints: `getPrimaryCategoryNavigation()`, `getSecondaryCategoryNavigation()`, etc.

#### API Integration
- Firebase ecosystem: Auth, Analytics, Messaging, Crashlytics
- Stripe payment integration
- Custom API service pattern with caching and error handling

### Docker Development Workflow

**Critical**: This project has production-grade Docker infrastructure. Use these commands:

```bash
# Development
./scripts/build.sh && ./scripts/run.sh

# View logs
./scripts/logs.sh

# Stop/restart
./scripts/stop.sh && ./scripts/restart.sh

# Production deployment
docker-compose -f docker-compose.prod.yml up -d
```

**Multi-service profiles**: Use `--profile with-database` and `--profile with-redis` for full stack.

### Code Quality Requirements

**Before any changes**:
1. Run `flutter analyze lib/shared/ --fatal-infos` (existing VS Code task)
2. Fix deprecated API usage - use `withValues()` instead of `withOpacity()`
3. Replace any `DesignSystem` references with `AppDesignSystem`
4. Remove `print()` statements - use proper logging

### Testing & Debugging
- Tests currently fail due to binding initialization - add `TestWidgetsFlutterBinding.ensureInitialized()` 
- Use `flutter run -d edge` for web testing
- MCP Dart SDK tools available for enhanced debugging

### Router Configuration
Routes defined in `main.dart` using GoRouter. Key patterns:
- Product detail: `/product/:id` → `ProductDetailScreen(productId: id)`
- Checkout flow: `/checkout/shipping` → `/payment` → `/review` → `/success`
- Admin routes: `/admin/dashboard`, `/manage/products`

### Firebase Integration
- Initialized with error handling in `main.dart`
- Silent logging configured to reduce console noise
- Push notifications via `ProductNotificationHelper.init()`

## Known Issues to Address

1. **251 lint issues** - mostly deprecated APIs (high priority)
2. **130+ packages need updates** - run `flutter pub upgrade --major-versions`
3. **Test suite broken** - needs binding initialization fixes
4. **Print statements in production** - replace with proper logging

## Development Priorities

1. **Foundation fixes** (code quality, deprecated APIs)
2. **Enhanced search** with filters and analytics
3. **Professional product management** with variants and reviews
4. **Business intelligence** with analytics dashboard

When implementing new features, follow the established feature-based architecture and leverage the existing navigation service patterns for consistency.