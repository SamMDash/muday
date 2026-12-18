class ProductDraftStorageKey {
  const ProductDraftStorageKey._();

  static String drafts(String userId) => 'product_drafts_$userId';
  static String lastDraft(String userId) => 'last_product_draft_$userId';
}
