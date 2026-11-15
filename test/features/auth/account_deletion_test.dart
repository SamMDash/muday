import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/features/auth/services/auth_api_service.dart';
import '../../helpers/mock_supabase.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeTestSupabase();
  });

  group('Account Deletion API Tests', () {
    test('AuthApiService has deleteAccount method defined', () {
      final apiService = AuthApiService();
      expect(apiService.deleteAccount, isNotNull);
    });
  });
}

