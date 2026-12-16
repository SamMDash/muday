import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/features/products/utils/product_draft_storage_key.dart';

void main() {
  group('ProductDraftStorageKey', () {
    test('isolates each seller account draft collection', () {
      expect(ProductDraftStorageKey.drafts('seller-a'), isNot(ProductDraftStorageKey.drafts('seller-b')));
    });

    test('isolates each seller account auto-recovery draft', () {
      expect(ProductDraftStorageKey.lastDraft('seller-a'), isNot(ProductDraftStorageKey.lastDraft('seller-b')));
    });

    test('uses separate keys for saved drafts and auto-recovery', () {
      expect(ProductDraftStorageKey.drafts('seller-a'), isNot(ProductDraftStorageKey.lastDraft('seller-a')));
    });
  });
}
