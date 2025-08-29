# Development Workflow and Guidelines

## GitHub Copilot Best Practices for This Project

### Getting the Most Out of Copilot

#### 1. Context-Aware Development
When working with Copilot in this project, keep these files open for better context:
- `lib/core/design/app_design_system.dart` - For UI consistency
- `lib/shared/models/` - For data model patterns
- Relevant provider files from `lib/features/*/providers/`

#### 2. Effective Prompting
Write descriptive comments before complex functions:
```dart
// Fetch user orders with pagination, handle offline state, 
// and sync with local storage for offline access
Future<List<Order>> fetchUserOrders(int page) async {
  // Copilot will provide better suggestions with this context
}
```

#### 3. Consistent Patterns
Copilot learns from existing patterns. Key patterns to maintain:

**State Management Pattern:**
```dart
class FeatureNotifier extends StateNotifier<FeatureState> {
  FeatureNotifier() : super(const FeatureState());
  
  Future<void> performAction() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      // Action implementation
      state = state.copyWith(isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}
```

**API Service Pattern:**
```dart
class FeatureService {
  static const String _baseUrl = ApiConfig.baseUrl;
  
  static Future<ResponseType> methodName() async {
    final token = await TokenStorage.getToken();
    final response = await http.post(
      Uri.parse('$_baseUrl/endpoint'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: json.encode(requestData),
    );
    
    if (response.statusCode == 200) {
      return ResponseType.fromJson(json.decode(response.body));
    } else {
      throw Exception('Failed to perform action');
    }
  }
}
```

### Feature Development Checklist

When adding new features:
- [ ] Create provider in `lib/features/[feature]/providers/`
- [ ] Add state class with immutable properties and copyWith
- [ ] Implement API service following established patterns
- [ ] Add local storage utilities if needed
- [ ] Create UI widgets with proper error handling
- [ ] Write unit tests for business logic
- [ ] Update relevant documentation

### Code Review Guidelines

Before submitting PRs:
1. **Run Analysis**: `flutter analyze` should pass without warnings
2. **Format Code**: `dart format lib test` for consistent formatting
3. **Test Coverage**: Maintain >80% coverage for new features
4. **Documentation**: Update relevant .md files for significant changes
5. **Copilot Optimization**: Ensure new patterns are consistent for future AI assistance

### Common Development Tasks

#### Adding a New Feature Module
```bash
# Create feature structure
mkdir -p lib/features/new_feature/{data,domain,presentation}
mkdir -p lib/features/new_feature/presentation/{pages,providers,widgets}

# Follow the established patterns in existing features
```

#### Working with State
- Always use `copyWith` for state updates
- Handle loading, success, and error states
- Use `const` constructors for immutable state classes

#### API Integration
- Use the established `ApiConfig` constants
- Handle authentication tokens consistently
- Implement proper error handling with user-friendly messages
- Consider offline scenarios

### Debugging Tips

#### Common Issues and Solutions
1. **State not updating**: Check if `copyWith` is used correctly
2. **Provider not found**: Verify provider is registered in widget tree
3. **API calls failing**: Check network connectivity and token validity
4. **Build failures**: Run `flutter clean && flutter pub get`

#### Development Tools
- Use Flutter DevTools for state inspection
- Enable logging with `AppLogger.getModuleLogger('ModuleName')`
- Use `debugPrint` instead of `print` for debugging

### Performance Considerations

#### State Management
- Use `select` for granular state subscriptions
- Avoid rebuilding entire widget trees unnecessarily
- Consider using `AsyncValue` for async state handling

#### UI Performance
- Use `const` constructors where possible
- Implement proper list item recycling
- Optimize image loading with `CachedNetworkImage`

### Testing Strategy

#### Unit Tests
Focus on business logic in providers and services:
```dart
void main() {
  group('FeatureNotifier', () {
    late FeatureNotifier notifier;
    
    setUp(() {
      notifier = FeatureNotifier();
    });
    
    test('initial state should be correct', () {
      expect(notifier.state, equals(const FeatureState()));
    });
  });
}
```

#### Widget Tests
Test UI components and user interactions:
```dart
void main() {
  testWidgets('widget should display data correctly', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(home: FeatureWidget()),
      ),
    );
    
    expect(find.text('Expected Text'), findsOneWidget);
  });
}
```

### Deployment Pipeline

#### Pre-deployment Checklist
- [ ] All tests passing: `flutter test`
- [ ] Code analysis clean: `flutter analyze`
- [ ] Build successful: `flutter build apk`
- [ ] Integration tests passing
- [ ] Version updated in `pubspec.yaml`
- [ ] Changelog updated

This guide helps maintain consistency and quality while maximizing the benefits of GitHub Copilot assistance.