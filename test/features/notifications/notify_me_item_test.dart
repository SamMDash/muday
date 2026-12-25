import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/features/notifications/utils/notify_me_storage.dart';

void main() {
  group('NotifyMeItem offline snapshot', () {
    test('round-trips the stable item identity and request metadata', () {
      final requestedAt = DateTime.utc(2026, 12, 25, 18, 0);
      final item = NotifyMeItem(
        id: 'e3aaf3e2-35ab-4d0d-8eac-c1c40d52e8a1',
        productId: '9dbf0b9a-46e2-43a9-90c4-f8b4cdbd5b1f',
        size: 'M',
        name: 'Habesha Kemis',
        image: 'https://cdn.example.test/kemis.jpg',
        price: 2500,
        requestedAt: requestedAt,
      );

      final restored = NotifyMeItem.fromJson(item.toJson());

      expect(restored.id, item.id);
      expect(restored.productId, item.productId);
      expect(restored.size, 'M');
      expect(restored.name, 'Habesha Kemis');
      expect(restored.image, item.image);
      expect(restored.price, 2500);
      expect(restored.requestedAt, requestedAt);
    });

    test('keeps optional size and product presentation fields nullable', () {
      final item = NotifyMeItem.fromJson({
        'id': 'e3aaf3e2-35ab-4d0d-8eac-c1c40d52e8a1',
        'productId': '9dbf0b9a-46e2-43a9-90c4-f8b4cdbd5b1f',
        'requestedAt': '2026-12-25T18:00:00.000Z',
      });

      expect(item.size, isNull);
      expect(item.name, isNull);
      expect(item.image, isNull);
      expect(item.price, isNull);
    });
  });
}
