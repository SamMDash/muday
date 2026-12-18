import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/shared/services/seller_service.dart';

void main() {
  group('SellerItem avatar resolution', () {
    test('uses profile photo_url when businessImages is empty', () {
      final seller = SellerItem.fromJson({
        'id': 'seller-1',
        'display_name': 'Test Seller',
        'photo_url': 'https://cdn.example.com/avatar.jpg',
      });

      expect(seller.imageUrl, 'https://cdn.example.com/avatar.jpg');
      expect(seller.primaryImageUrl, 'https://cdn.example.com/avatar.jpg');
    });

    test('falls back to seller profile logoUrl and business images', () {
      final seller = SellerItem.fromJson({
        'id': 'seller-2',
        'display_name': 'Shop Name',
        'seller_profile': {
          'logoUrl': 'https://cdn.example.com/logo.png',
          'businessImages': ['https://cdn.example.com/store.jpg'],
        },
      });

      expect(seller.imageUrl, 'https://cdn.example.com/logo.png');
      expect(seller.primaryImageUrl, 'https://cdn.example.com/logo.png');
      expect(seller.businessImages, ['https://cdn.example.com/store.jpg']);
    });

    test('maps self-registered sellers to pending verification', () {
      final seller = SellerItem.fromJson({
        'id': 'seller-3',
        'display_name': 'Pending Seller',
        'seller_profile': {
          'registrationType': 'self-registered',
          'approvalStatus': 'pending',
          'isVerified': false,
        },
      });

      expect(seller.isVerified, isFalse);
      expect(seller.registrationType, 'self-registered');
      expect(seller.approvalStatus, 'pending');
    });

    test('maps admin-created sellers to verified status', () {
      final seller = SellerItem.fromJson({
        'id': 'seller-4',
        'display_name': 'Verified Seller',
        'seller_profile': {
          'registrationType': 'admin-created',
          'approvalStatus': 'approved',
          'isVerified': true,
        },
      });

      expect(seller.isVerified, isTrue);
      expect(seller.registrationType, 'admin-created');
      expect(seller.approvalStatus, 'approved');
    });
  });
}
