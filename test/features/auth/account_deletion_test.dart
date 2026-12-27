import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/features/auth/services/auth_api_service.dart';
import '../../helpers/mock_supabase.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeTestSupabase();
  });

  group('Account Deletion API', () {
    test('exposes the email request and confirmation operations', () {
      final apiService = AuthApiService();
      expect(apiService.requestAccountDeletion, isA<Function>());
      expect(apiService.confirmAccountDeletion, isA<Function>());
    });
  });
}
