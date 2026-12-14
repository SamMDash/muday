import type { Metadata } from 'next';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { money, CATEGORIES } from '@/lib/catalogue';
import { updateSellerProduct } from './actions';

export const metadata: Metadata = {
  title: 'Manage seller products',
  robots: { index: false, follow: false },
};

const fieldClass = 'mt-1 h-11 w-full rounded-lg border border-line bg-surface px-3 text-sm font-normal text-ink outline-none focus:border-accent';
const subcategories = [
  "MEN'S HABESHA WEAR", 'CASUAL HABESHA DRESS', 'WEDDING HABESHA DRESS', 'MODERN HABESHA DRESS',
  'DRESSES', 'SCARVES', 'EVENING WEAR', 'CASUAL WEAR',
  'JACKET', 'BAGS', 'SHOES', 'LEATHER ACCESSORIES',
  'NECKLACE', 'BRACELET', 'RINGS', 'EARRING',
  'ARTS', 'BOOKS', 'HOME DECOR', 'MISCELLANEOUS',
];

const statusClass = (status: string) => ({
  approved: 'bg-success-soft text-success',
  rejected: 'bg-danger-soft text-danger',
  pending: 'bg-warning-soft text-warning',
  inactive: 'bg-surface-variant text-muted',
}[status] ?? 'bg-surface-variant text-muted');

export default async function SellerProductsPage({
  searchParams,
}: {
  searchParams: Promise<{ error?: string; updated?: string; created?: string }>;
}) {
  const params = await searchParams;
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=%2Fseller%2Fdashboard%2Fproducts');

  const [{ data: profile }, { data: shop }] = await Promise.all([
    supabase.from('profiles').select('role').eq('id', user.id).maybeSingle(),
    supabase.from('seller_profiles').select('id, approval_status').eq('id', user.id).maybeSingle(),
  ]);
  if (profile?.role !== 'seller' || !shop) redirect('/seller');

  const { data: products, error } = await supabase
    .from('products')
    .select('id, name, description, brand, category, manufacturer, price, currency, status, count_in_stock, images, created_at')
    .eq('seller_id', user.id)
    .order('created_at', { ascending: false })
    .limit(100);

  return (
    <>
      <SiteHeader userEmail={user.email ?? null} />
      <main id="main" className="container-page py-10 lg:py-14">
        <div className="flex flex-wrap items-end justify-between gap-4">
          <div>
            <p className="text-[11px] font-semibold uppercase tracking-[0.2em] text-accent">SELLER SPACE</p>
            <h1 className="mt-2 font-display text-[32px] tracking-tight text-heading sm:text-[38px]">Product management</h1>
            <p className="mt-2 text-sm text-muted">Create listings and maintain product descriptions, categories, photos, prices and stock.</p>
          </div>
          <div className="flex items-center gap-4">
            <Link href="/seller/dashboard" className="text-sm font-semibold text-accent hover:underline">Back to dashboard</Link>
            {shop.approval_status === 'approved' && <Link href="/seller/dashboard/products/create" className="inline-flex h-11 items-center rounded-full bg-accent px-5 text-sm font-semibold text-on-accent hover:bg-accent-hover">Add product</Link>}
          </div>
        </div>

        {params.updated && <p role="status" className="mt-6 rounded-[var(--radius-sm)] bg-success-soft px-4 py-3 text-sm text-success">Product details saved successfully.</p>}
        {params.created && <p role="status" className="mt-6 rounded-[var(--radius-sm)] bg-success-soft px-4 py-3 text-sm text-success">Your product was submitted for review. It will appear in the public catalogue after approval.</p>}
        {params.error && <p role="alert" className="mt-6 rounded-[var(--radius-sm)] bg-danger-soft px-4 py-3 text-sm text-danger">{params.error}</p>}
        {error && <p role="alert" className="mt-6 rounded-[var(--radius-sm)] bg-danger-soft px-4 py-3 text-sm text-danger">Your products could not be loaded. Refresh the page or contact seller support.</p>}

        {shop.approval_status !== 'approved' && (
          <p className="mt-6 rounded-[var(--radius-sm)] bg-warning-soft px-4 py-3 text-sm text-warning">
            Your seller application is not approved yet. You can prepare product information, but listings remain unavailable to customers until approval.
          </p>
        )}

        {!products?.length ? (
          <section className="mt-8 rounded-[var(--radius)] border border-line bg-surface px-6 py-14 text-center">
            <h2 className="font-display text-2xl text-heading">No products yet</h2>
            <p className="mx-auto mt-2 max-w-md text-sm leading-6 text-muted">Create your first product listing with photos, pricing and inventory details.</p>
            {shop.approval_status === 'approved' && <Link href="/seller/dashboard/products/create" className="mt-5 inline-flex h-11 items-center rounded-full bg-accent px-5 text-sm font-semibold text-on-accent hover:bg-accent-hover">Create your first product</Link>}
          </section>
        ) : (
          <div className="mt-8 space-y-4">
            {products.map((product) => (
              <article key={product.id} className="rounded-[var(--radius)] border border-line bg-surface p-5 sm:p-6">
                <div className="mb-4 flex flex-wrap items-center justify-between gap-3">
                  <div>
                    <h2 className="font-semibold text-heading">{product.name}</h2>
                    <p className="mt-1 text-xs text-muted">Product ID · {product.id.slice(0, 8).toUpperCase()}</p>
                  </div>
                  <span className={`rounded-full px-3 py-1.5 text-[10px] font-semibold uppercase ${statusClass(product.status ?? 'pending')}`}>{product.status ?? 'pending'}</span>
                </div>
                <form action={updateSellerProduct} encType="multipart/form-data" className="space-y-4">
                  <input type="hidden" name="productId" value={product.id} />
                  <div className="grid gap-3 sm:grid-cols-2">
                    <label className="text-xs font-semibold text-muted sm:col-span-2">Product name
                      <input name="name" required maxLength={200} defaultValue={product.name} className={fieldClass} />
                    </label>
                    <label className="text-xs font-semibold text-muted sm:col-span-2">Description
                      <textarea name="description" required minLength={20} maxLength={5000} rows={4} defaultValue={product.description ?? ''} className="mt-1 w-full rounded-lg border border-line bg-surface px-3 py-2 text-sm font-normal text-ink outline-none focus:border-accent" />
                    </label>
                    <label className="text-xs font-semibold text-muted">Main category
                      <select name="brand" required defaultValue={product.brand ?? ''} className={fieldClass}>
                        <option value="" disabled>Select category</option>
                        {CATEGORIES.map((item) => <option key={item.code} value={item.code}>{item.label}</option>)}
                      </select>
                    </label>
                    <label className="text-xs font-semibold text-muted">Subcategory
                      <input name="category" required list={`product-subcategories-${product.id}`} defaultValue={product.category ?? ''} className={fieldClass} />
                      <datalist id={`product-subcategories-${product.id}`}>{subcategories.map((item) => <option key={item} value={item} />)}</datalist>
                    </label>
                    <label className="text-xs font-semibold text-muted">Maker / manufacturer
                      <input name="manufacturer" maxLength={120} defaultValue={product.manufacturer ?? ''} className={fieldClass} />
                    </label>
                    <label className="text-xs font-semibold text-muted">Price ({product.currency ?? 'ETB'})
                      <input name="price" type="number" required min="0.01" step="0.01" defaultValue={Number(product.price)} className={`tnum ${fieldClass}`} />
                    </label>
                    <label className="text-xs font-semibold text-muted">Available stock
                      <input name="stock" type="number" required min="0" step="1" defaultValue={product.count_in_stock ?? 0} className={`tnum ${fieldClass}`} />
                    </label>
                  </div>
                  {Array.isArray(product.images) && product.images.length > 0 && (
                    <div>
                      <p className="text-xs font-semibold text-muted">Current photos · select any to remove</p>
                      <div className="mt-2 grid grid-cols-3 gap-2 sm:grid-cols-5">
                        {product.images.map((url: string) => (
                          <label key={url} className="overflow-hidden rounded-lg border border-line bg-surface-variant">
                            <img src={url} alt={`${product.name} product photo`} className="aspect-square w-full object-cover" />
                            <span className="flex items-center gap-1.5 p-2 text-[10px] text-muted">
                              <input type="checkbox" name="removeImages" value={url} className="accent-current" /> Remove
                            </span>
                          </label>
                        ))}
                      </div>
                    </div>
                  )}
                  <label className="block text-xs font-semibold text-muted">Add or replace product photos
                    <input name="images" type="file" multiple accept="image/jpeg,image/png,image/webp,image/avif" className="mt-2 block w-full text-sm font-normal text-muted file:mr-3 file:rounded-full file:border-0 file:bg-accent-soft file:px-4 file:py-2 file:text-xs file:font-semibold file:text-accent" />
                    <span className="mt-1 block text-[11px] font-normal text-muted-2">Up to 8 total photos · JPG, PNG, WebP or AVIF · 8 MB maximum each.</span>
                  </label>
                  <div className="flex flex-wrap items-center justify-between gap-3 border-t border-line-light pt-3">
                    <p className="text-xs text-muted-2">{Number(product.count_in_stock ?? 0) === 0 ? 'Out of stock' : `${Number(product.count_in_stock)} available`} · {money(Number(product.price), product.currency ?? 'ETB')}</p>
                    <button type="submit" className="h-11 rounded-full bg-accent px-5 text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover">Save product</button>
                  </div>
                </form>
                <p className="mt-3 text-xs text-muted-2">{Number(product.count_in_stock ?? 0) === 0 ? 'Out of stock' : `${Number(product.count_in_stock)} available`} · {money(Number(product.price), product.currency ?? 'ETB')}</p>
              </article>
            ))}
          </div>
        )}
        <p className="mt-6 text-xs leading-5 text-muted-2">All changes to product information and photos are saved to your seller-owned listing. Approval status is controlled separately and cannot be changed from this screen.</p>
      </main>
      <SiteFooter />
    </>
  );
}
