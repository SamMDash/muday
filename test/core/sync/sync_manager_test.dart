import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/core/sync/sync_manager.dart';

void main() {
  group('SyncOperation retry policy', () {
    SyncOperation operation({
      int retries = 0,
      int maxRetries = 3,
      DateTime? lastRetryTime,
    }) {
      return SyncOperation(
        id: 1,
        endpoint: 'cart/set',
        method: 'PUT',
        entityType: 'cart',
        entityId: 'account|product',
        retries: retries,
        maxRetries: maxRetries,
        createdAt: DateTime.now(),
        lastRetryTime: lastRetryTime,
      );
    }

    test('new operations are immediately eligible', () {
      expect(operation().isReadyForRetry, isTrue);
    });

    test('first retry waits ten seconds', () {
      final now = DateTime.now();
      expect(
        operation(
          retries: 1,
          lastRetryTime: now.subtract(const Duration(seconds: 9)),
        ).isReadyForRetry,
        isFalse,
      );
      expect(
        operation(
          retries: 1,
          lastRetryTime: now.subtract(const Duration(seconds: 11)),
        ).isReadyForRetry,
        isTrue,
      );
    });

    test('retry delay grows exponentially and caps at five minutes', () {
      final now = DateTime.now();
      expect(
        operation(
          retries: 2,
          lastRetryTime: now.subtract(const Duration(seconds: 19)),
        ).isReadyForRetry,
        isFalse,
      );
      expect(
        operation(
          retries: 2,
          lastRetryTime: now.subtract(const Duration(seconds: 21)),
        ).isReadyForRetry,
        isTrue,
      );
      expect(
        operation(
          retries: 8,
          maxRetries: 10,
          lastRetryTime: now.subtract(const Duration(seconds: 299)),
        ).isReadyForRetry,
        isFalse,
      );
      expect(
        operation(
          retries: 8,
          maxRetries: 10,
          lastRetryTime: now.subtract(const Duration(seconds: 301)),
        ).isReadyForRetry,
        isTrue,
      );
    });

    test('retry count limit is enforced independently', () {
      expect(operation(retries: 2, maxRetries: 3).canRetry, isTrue);
      expect(operation(retries: 3, maxRetries: 3).canRetry, isFalse);
    });
  });
}
