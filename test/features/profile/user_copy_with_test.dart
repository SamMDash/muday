import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/features/profile/data/models/user.dart';

void main() {
  test('copyWith updates profile fields without changing account identity', () {
    final original = User(
      id: 'user-1',
      name: 'Original Name',
      email: 'user@example.test',
      displayName: 'Original',
      role: 'seller',
      phoneNumber: '+251900000000',
      sellerProfile: const {
        'businessName': 'Original Shop',
        'businessCategory': 'Fashion',
      },
      registrationFeePaid: true,
    );

    final updated = original.copyWith(
      name: 'Updated Name',
      displayName: 'Updated Name',
      sellerProfile: {
        ...?original.sellerProfile,
        'businessName': 'Updated Shop',
      },
    );

    expect(updated.id, original.id);
    expect(updated.email, original.email);
    expect(updated.role, original.role);
    expect(updated.name, 'Updated Name');
    expect(updated.displayName, 'Updated Name');
    expect(updated.phoneNumber, original.phoneNumber);
    expect(updated.registrationFeePaid, isTrue);
    expect(updated.sellerProfile?['businessName'], 'Updated Shop');
    expect(updated.sellerProfile?['businessCategory'], 'Fashion');
  });
}
