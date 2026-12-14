import type { Metadata } from 'next';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { CATEGORIES } from '@/lib/catalogue';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { createSellerProduct } from './actions';

export const metadata: Metadata = {
  title: 'Add a product',
  robots: { index: false, follow: false },
};

const fieldClass = 'mt-1.5 h-12 w-full rounded-[var(--radius-sm)] border border-line bg-surface px-4 text-sm text-ink placeholder:text-muted-2 focus:border-accent focus:outline-none focus-visible:ring-2 focus-visible:ring-accent/20';
const subcategories = [
  "MEN'S HABESHA WEAR", 'CASUAL HABESHA DRESS', 'WEDDING HABESHA DRESS', 'MODERN HABESHA DRESS',
  'DRESSES', 'SCARVES', 'EVENING WEAR', 'CASUAL WEAR',
  'JACKET', 'BAGS', 'SHOES', 'LEATHER ACCESSORIES',
  'NECKLACE', 'BRACELET', 'RINGS', 'EARRING',
  'ARTS', 'BOOKS', 'HOME DECOR', 'MISCELLANEOUS',
];

export default async function CreateSellerProductPage({
  searchParams,
}: {
  searchParams: Promise<{ error?: string }>;
}) {
  const params = await searchParams;
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=%2Fseller%2Fdashboard%2Fproducts%2Fcreate');
  const [{ data: profile }, { data: shop }] = await Promise.all([
    supabase.from('profiles').select('role').eq('id', user.id).maybeSingle(),
    supabase.from('seller_profiles').select('approval_status').eq('id', user.id).maybeSingle(),
  ]);
  if (profile?.role !== 'seller' || !shop) redirect('/seller');
  if (shop.approval_status !== 'approved') redirect('/seller/dashboard/products?error=' + encodeURIComponent('Your seller account must be approved before submitting product listings.'));

  return (
    <>
      <SiteHeader userEmail={user.email ?? null} />
      <main id="main" className="container-page max-w-4xl py-10 lg:py-14">
        <div className="flex flex-wrap items-end justify-between gap-4">
          <div>
            <p className="text-[11px] font-semibold uppercase tracking-[0.2em] text-accent">SELLER SPACE</p>
            <h1 className="mt-2 font-display text-[32px] tracking-tight text-heading sm:text-[38px]">Add a product</h1>
            <p className="mt-2 text-sm text-muted">Create a complete listing for the MUDAY catalogue.</p>
          </div>
          <Link href="/seller/dashboard/products" className="text-sm font-semibold text-accent hover:underline">Back to products</Link>
        </div>

        {params.error && <p role="alert" className="mt-6 rounded-[var(--radius-sm)] bg-danger-soft px-4 py-3 text-sm text-danger">{params.error}</p>}

        <form action={createSellerProduct} encType="multipart/form-data" className="mt-7 space-y-6">
          <section className="rounded-[var(--radius)] border border-line bg-surface p-5 sm:p-7">
            <h2 className="font-display text-xl text-heading">Product details</h2>
            <div className="mt-5 grid gap-4 sm:grid-cols-2">
              <label className="block text-sm font-medium text-ink sm:col-span-2">Product name *
                <input name="name" required maxLength={160} placeholder="e.g. Handwoven Habesha Netela" className={fieldClass} />
              </label>
              <label className="block text-sm font-medium text-ink sm:col-span-2">Description *
                <textarea name="description" required minLength={20} maxLength={5000} rows={6} placeholder="Describe materials, craftsmanship, fit, dimensions and what makes this product distinctive." className="mt-1.5 w-full rounded-[var(--radius-sm)] border border-line bg-surface px-4 py-3 text-sm text-ink placeholder:text-muted-2 focus:border-accent focus:outline-none focus-visible:ring-2 focus-visible:ring-accent/20" />
              </label>
              <label className="block text-sm font-medium text-ink">Main category *
                <select name="brand" required defaultValue="" className={fieldClass}>
                  <option value="" disabled>Select a category</option>
                  {CATEGORIES.map((category) => <option key={category.code} value={category.code}>{category.label}</option>)}
                </select>
              </label>
              <label className="block text-sm font-medium text-ink">Subcategory *
                <input name="category" required list="muday-product-subcategories" maxLength={80} placeholder="Choose or enter a subcategory" className={fieldClass} />
                <datalist id="muday-product-subcategories">{subcategories.map((item) => <option key={item} value={item} />)}</datalist>
              </label>
              <label className="block text-sm font-medium text-ink">Maker / manufacturer
                <input name="manufacturer" maxLength={120} placeholder="Your shop or maker name" className={fieldClass} />
              </label>
              <label className="block text-sm font-medium text-ink">SKU <span className="font-normal text-muted-2">(optional)</span>
                <input name="sku" maxLength={80} placeholder="Your internal product code" className={fieldClass} />
              </label>
            </div>
          </section>

          <section className="rounded-[var(--radius)] border border-line bg-surface p-5 sm:p-7">
            <h2 className="font-display text-xl text-heading">Pricing and inventory</h2>
            <div className="mt-5 grid gap-4 sm:grid-cols-3">
              <label className="block text-sm font-medium text-ink">Price *
                <input name="price" type="number" required min="0.01" step="0.01" placeholder="0.00" className={fieldClass} />
              </label>
              <label className="block text-sm font-medium text-ink">Currency *
                <select name="currency" defaultValue="ETB" className={fieldClass}><option value="ETB">ETB · Ethiopian Birr</option><option value="USD">USD · US Dollar</option></select>
              </label>
              <label className="block text-sm font-medium text-ink">Available stock *
                <input name="stock" type="number" required min="0" step="1" defaultValue="1" className={fieldClass} />
              </label>
            </div>
          </section>

          <section className="rounded-[var(--radius)] border border-line bg-surface p-5 sm:p-7">
            <h2 className="font-display text-xl text-heading">Product photography</h2>
            <p className="mt-2 text-sm leading-6 text-muted">Upload one to eight clear product photos. The first photo becomes the main catalogue image.</p>
            <label className="mt-5 block text-sm font-medium text-ink">Product photos *
              <input name="images" type="file" required multiple accept="image/jpeg,image/png,image/webp,image/avif" className="mt-2 block w-full text-sm text-muted file:mr-3 file:rounded-full file:border-0 file:bg-accent-soft file:px-4 file:py-2.5 file:text-xs file:font-semibold file:text-accent" />
              <span className="mt-1.5 block text-xs text-muted-2">JPG, PNG, WebP or AVIF · up to 3 MB each · maximum 8 photos.</span>
            </label>
          </section>

          <div className="rounded-[var(--radius-sm)] bg-warning-soft p-4 text-sm leading-6 text-warning">
            New listings are submitted as pending and are not visible to customers until reviewed and approved by MUDAY.
          </div>
          <div className="flex flex-wrap items-center gap-4">
            <button type="submit" className="inline-flex h-12 items-center rounded-full bg-accent px-7 text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover">Submit product for review</button>
            <Link href="/seller/dashboard/products" className="text-sm font-medium text-muted hover:text-accent">Cancel</Link>
          </div>
        </form>
      </main>
      <SiteFooter />
    </>
  );
}
