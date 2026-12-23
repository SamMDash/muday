import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A mock implementation of [LocalStorage] that does not hit native storage,
/// suitable for initializing Supabase in unit/widget tests.
class MockLocalStorage extends LocalStorage {
  const MockLocalStorage();

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> accessToken() async => null;

  @override
  Future<void> persistSession(String session) async {}

  @override
  Future<bool> hasAccessToken() async => false;

  @override
  Future<void> removePersistedSession() async {}
}

/// Initializes the global [Supabase] singleton with mock credentials
/// and a mock local storage to prevent tests from crashing.
Future<void> initializeTestSupabase() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Seed dotenv with empty values so ApiConfig getters (baseUrl, etc.)
  // return safe defaults rather than throwing NotInitializedError.
  dotenv.testLoad(fileInput: '');
  SharedPreferences.setMockInitialValues({});
  try {
    await Supabase.initialize(
      url: 'https://placeholder.supabase.co',
      publishableKey: 'sb_publishable_LzzWqLkrEHdcKyMg0OHbTg_DdNELAmT',
      authOptions: const FlutterAuthClientOptions(
        localStorage: MockLocalStorage(),
      ),
    );
  } catch (_) {
    // Supabase can only be initialized once. If it's already initialized,
    // we ignore the error.
  }
}

/// A fake implementation of [PostgrestFilterBuilder] for mocking queries.
class FakePostgrestFilterBuilder extends Fake
    implements PostgrestFilterBuilder<List<Map<String, dynamic>>> {
  final dynamic responseData;
  FakePostgrestFilterBuilder(this.responseData);

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> inFilter(
    String column,
    List values,
  ) {
    return this;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    // Supabase filter/transform methods are fluent; the test fake keeps the
    // configured response unchanged while allowing query chains such as eq/order.
    if (invocation.memberName == #eq ||
        invocation.memberName == #order ||
        invocation.memberName == #ilike ||
        invocation.memberName == #limit) {
      return this;
    }
    return super.noSuchMethod(invocation);
  }

  @override
  Future<U> then<U>(
    FutureOr<U> Function(List<Map<String, dynamic>>) onValue, {
    Function? onError,
  }) {
    final List<Map<String, dynamic>> data = (responseData as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    return Future.value(data).then(onValue, onError: onError);
  }
}

/// A fake implementation of [SupabaseQueryBuilder] for mocking table queries.
class FakeSupabaseQueryBuilder extends Fake implements SupabaseQueryBuilder {
  final dynamic responseData;
  FakeSupabaseQueryBuilder(this.responseData);

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> select([String columns = '*']) {
    return FakePostgrestFilterBuilder(responseData);
  }
}

/// A fake implementation of [SupabaseClient] that returns configured mock data
/// for table queries.
class FakeGoTrueClient extends Fake implements GoTrueClient {
  FakeGoTrueClient(this.userId);

  final String? userId;

  @override
  User? get currentUser => userId == null ? null : User(
            id: userId!,
            appMetadata: const <String, dynamic>{},
            userMetadata: const <String, dynamic>{},
            aud: 'authenticated',
            createdAt: DateTime.utc(2026, 1, 1).toIso8601String(),
          );

  @override
  Session? get currentSession => userId == null
      ? null
      : Session(
          accessToken: 'test-access-token',
          tokenType: 'bearer',
          user: User(
            id: userId!,
            appMetadata: const <String, dynamic>{},
            userMetadata: const <String, dynamic>{},
            aud: 'authenticated',
            createdAt: DateTime.utc(2026, 1, 1).toIso8601String(),
          ),
        );
}

class FakeSupabaseClient extends Fake implements SupabaseClient {
  final Map<String, dynamic> mockResponses;
  final GoTrueClient _auth;

  FakeSupabaseClient(
    this.mockResponses, {
    String? authenticatedUserId,
  }) : _auth = FakeGoTrueClient(authenticatedUserId);

  @override
  GoTrueClient get auth => _auth;

  @override
  SupabaseQueryBuilder from(String table) {
    return FakeSupabaseQueryBuilder(mockResponses[table] ?? []);
  }
}
