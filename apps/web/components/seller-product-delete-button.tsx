'use client';

import { deleteSellerProduct } from '@/app/seller/dashboard/products/actions';

export function SellerProductDeleteButton({
  productId,
  productName,
}: {
  productId: string;
  productName: string;
}) {
  return (
    <form
      action={deleteSellerProduct}
      onSubmit={(event) => {
        if (!window.confirm(`Delete "${productName}"? This removes the listing from MUDAY and cannot be undone.`)) {
          event.preventDefault();
        }
      }}
    >
      <input type="hidden" name="productId" value={productId} />
      <button
        type="submit"
        className="inline-flex h-8 items-center rounded-full border border-danger/30 px-3 text-xs font-semibold text-danger transition-colors hover:border-danger hover:bg-danger-soft"
      >
        Delete listing
      </button>
    </form>
  );
}
