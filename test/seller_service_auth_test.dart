import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/shared/services/seller_service.dart';
import 'helpers/mock_supabase.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeTestSupabase();
  });

  group('SellerService authentication boundary', () {
    test('seller catalogue reads return no data without a session', () async {
      final categoryResult =
          await SellerService.getSellersByCategoryResult('CHIFFON');

      expect(categoryResult.sellers, isEmpty);
      expect(categoryResult.isFallback, isTrue);
      expect(await SellerService.getTopSellers(), isEmpty);
      expect(await SellerService.getAllSellers(), isEmpty);
      expect(await SellerService.getSellerProfile('seller-1'), isNull);
    });

    test('seller actions reject unauthenticated callers', () async {
      expect(await SellerService.followSeller('seller-1'), isNull);
      expect(
        await SellerService.contactSeller(
          'seller-1',
          subject: 'Question',
          message: 'Hello',
        ),
        isFalse,
      );
      expect(await SellerService.reportSeller('seller-1', 'spam'), isNull);
    });
  });
}
