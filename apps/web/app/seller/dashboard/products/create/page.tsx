import type { Metadata } from 'next';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { CATEGORIES, PRODUCT_SUBCATEGORIES } from '@/lib/catalogue';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { SellerImageUploader } from '@/components/seller-image-uploader';
import { createSellerProduct } from './actions';

export const metadata: Metadata = {
  title: 'Add a product',
  robots: { index: false, follow: false },
};

const fieldClass = 'mt-2 h-12 w-full rounded-xl border border-line bg-bg px-4 text-sm text-ink placeholder:text-muted-2 transition-colors focus:border-accent focus:outline-none focus-visible:ring-2 focus-visible:ring-accent/20';
const sectionClass = 'rounded-2xl border border-line bg-surface p-5 shadow-[0_8px_30px_rgba(0,0,0,0.035)] sm:p-7';
const labelClass = 'block text-sm font-semibold text-ink';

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
      <main id="main" className="container-page max-w-[1240px] py-7 sm:py-10 lg:py-12">
        <div className="mb-7 flex flex-wrap items-center justify-between gap-4">
          <div className="flex items-center gap-2 text-xs font-medium text-muted">
            <Link href="/seller/dashboard" className="transition-colors hover:text-accent">Seller dashboard</Link>
            <span aria-hidden="true">/</span>
            <Link href="/seller/dashboard/products" className="transition-colors hover:text-accent">Products</Link>
            <span aria-hidden="true">/</span>
            <span className="text-ink">Add product</span>
          </div>
          <Link href="/seller/dashboard/products" className="inline-flex h-10 items-center gap-2 rounded-full border border-line bg-surface px-4 text-sm font-semibold text-ink transition-colors hover:border-accent/50 hover:text-accent">
            <span aria-hidden="true">←</span> Back to products
          </Link>
        </div>

        <header className="relative mb-7 overflow-hidden rounded-3xl border border-line bg-surface px-6 py-7 sm:px-8 sm:py-9">
          <div aria-hidden="true" className="pointer-events-none absolute inset-y-0 right-0 w-1/3 opacity-[0.08]" style={{ backgroundImage: 'radial-gradient(circle at 2px 2px, var(--color-accent) 1px, transparent 0)', backgroundSize: '14px 14px', maskImage: 'linear-gradient(to left, black, transparent)' }} />
          <div className="relative max-w-2xl">
            <p className="text-[11px] font-bold uppercase tracking-[0.22em] text-accent">Seller workspace</p>
            <h1 className="mt-2 font-display text-3xl font-semibold tracking-tight text-heading sm:text-[38px]">Bring your product to MUDAY.</h1>
            <p className="mt-3 max-w-xl text-sm leading-6 text-muted">Create a clear, complete listing so customers can discover what makes your product worth choosing.</p>
            <div className="mt-5 flex flex-wrap gap-2 text-xs font-medium text-muted">
              <span className="rounded-full bg-bg px-3 py-1.5">01 · Product details</span>
              <span className="rounded-full bg-bg px-3 py-1.5">02 · Price & stock</span>
              <span className="rounded-full bg-bg px-3 py-1.5">03 · Photography</span>
            </div>
          </div>
        </header>

        {params.error && <p role="alert" className="mb-6 rounded-xl border border-danger/20 bg-danger-soft px-4 py-3 text-sm text-danger">{params.error}</p>}

        <div className="grid items-start gap-6 lg:grid-cols-[minmax(0,1fr)_290px] lg:gap-8">
          <form action={createSellerProduct} encType="multipart/form-data" className="min-w-0 space-y-5">
            <section className={sectionClass}>
              <div className="flex items-start gap-3">
                <span className="flex size-10 shrink-0 items-center justify-center rounded-xl bg-accent/10 text-sm font-bold text-accent">01</span>
                <div>
                  <h2 className="font-display text-xl font-semibold text-heading">Product details</h2>
                  <p className="mt-1 text-sm leading-5 text-muted">Give your listing a recognisable name and useful product information.</p>
                </div>
              </div>
              <div className="mt-6 grid gap-x-5 gap-y-5 sm:grid-cols-2">
                <label className={`${labelClass} sm:col-span-2`}>Product name <span className="text-danger">*</span>
                  <input name="name" required minLength={3} maxLength={160} placeholder="e.g. Handwoven Habesha Netela" className={fieldClass} />
                </label>
                <label className={`${labelClass} sm:col-span-2`}>Description <span className="text-danger">*</span>
                  <textarea name="description" required minLength={20} maxLength={2000} rows={5} placeholder="Describe materials, craftsmanship, fit, dimensions and what makes this product distinctive." className="mt-2 w-full rounded-xl border border-line bg-bg px-4 py-3 text-sm leading-6 text-ink placeholder:text-muted-2 transition-colors focus:border-accent focus:outline-none focus-visible:ring-2 focus-visible:ring-accent/20" />
                  <span className="mt-1.5 block text-xs font-normal text-muted">Be specific. Helpful descriptions reduce uncertainty before purchase.</span>
                </label>
                <label className={labelClass}>Main category <span className="text-danger">*</span>
                  <select name="mainCategory" required defaultValue="" className={fieldClass}>
                    <option value="" disabled>Select a category</option>
                    {CATEGORIES.map((category) => <option key={category.code} value={category.code}>{category.label}</option>)}
                  </select>
                </label>
                <label className={labelClass}>Subcategory <span className="text-danger">*</span>
                  <input name="subcategory" required list="muday-product-subcategories" maxLength={80} placeholder="Choose or enter a subcategory" className={fieldClass} />
                  <datalist id="muday-product-subcategories">{Object.values(PRODUCT_SUBCATEGORIES).flat().map((item) => <option key={item} value={item} />)}</datalist>
                </label>
                <label className={`${labelClass} sm:col-span-2`}>Product specifications <span className="font-normal text-muted">(optional)</span>
                  <textarea name="specifications" rows={4} maxLength={1500} placeholder="Size: M&#10;Colour: Black&#10;Material: Cotton" className={fieldClass} />
                  <span className="text-xs font-normal text-muted">One key: value detail per line. Add only attributes relevant to this product.</span>
                </label>
                <label className={labelClass}>Product brand <span className="font-normal text-muted">(optional)</span>
                  <input name="productBrand" maxLength={120} placeholder="Actual product or brand name" className={fieldClass} />
                </label>
                <label className={labelClass}>Maker / manufacturer <span className="font-normal text-muted">(optional)</span>
                  <input name="manufacturer" maxLength={120} placeholder="Your shop or maker name" className={fieldClass} />
                </label>
                <label className={labelClass}>SKU <span className="font-normal text-muted">(optional)</span>
                  <input name="sku" maxLength={80} placeholder="Your internal product code" className={fieldClass} />
                </label>
              </div>
            </section>

            <section className={sectionClass}>
              <div className="flex items-start gap-3">
                <span className="flex size-10 shrink-0 items-center justify-center rounded-xl bg-accent/10 text-sm font-bold text-accent">02</span>
                <div>
                  <h2 className="font-display text-xl font-semibold text-heading">Pricing and inventory</h2>
                  <p className="mt-1 text-sm leading-5 text-muted">Set the customer-facing price and the quantity you can fulfil.</p>
                </div>
              </div>
              <div className="mt-6 grid gap-5 sm:grid-cols-3">
                <label className={labelClass}>Price <span className="text-danger">*</span>
                  <input name="price" type="number" required min="0.01" max="999999999.99" step="0.01" placeholder="0.00" className={fieldClass} />
                </label>
                <label className={labelClass}>Currency <span className="text-danger">*</span>
                  <select name="currency" defaultValue="ETB" className={fieldClass}><option value="ETB">ETB · Ethiopian Birr</option><option value="USD">USD · US Dollar</option>
                        <option value="EUR">EUR · Euro</option></select>
                </label>
                <label className={labelClass}>Availability <span className="text-danger">*</span>
                  <select name="availabilityStatus" defaultValue="available" className={fieldClass}>
                    <option value="available">Available</option>
                    <option value="limited">Limited quantity</option>
                    <option value="out_of_stock">Out of stock</option>
                    <option value="sold">Sold</option>
                  </select>
                </label>
                <label className={labelClass}>Exact quantity (optional)
                  <input name="stock" type="number" min="1" step="1" placeholder="Leave blank if unspecified" className={fieldClass} />
                  <span className="mt-1 block text-xs font-normal text-muted">Required for Limited quantity. Leave blank for Available when you do not track an exact count.</span>
                </label>
              </div>
            </section>

            <section className={sectionClass}>
              <div className="flex items-start gap-3">
                <span className="flex size-10 shrink-0 items-center justify-center rounded-xl bg-accent/10 text-sm font-bold text-accent">03</span>
                <div>
                  <h2 className="font-display text-xl font-semibold text-heading">Product photography</h2>
                  <p className="mt-1 text-sm leading-5 text-muted">Show the details, texture and finish customers cannot experience through a screen.</p>
                </div>
              </div>
              <div className="mt-6">
                <SellerImageUploader
                  name="imageUrls"
                  title="Product photos *"
                  description="JPG, PNG, WebP or AVIF · up to 3 MB each · maximum 8 photos. The first photo becomes the main catalogue image."
                  folder="products"
                  preset="product"
                  maxFiles={8}
                  maxFileSizeMb={3}
                />
              </div>
            </section>

            <div className="flex flex-col-reverse gap-3 border-t border-line pt-5 sm:flex-row sm:items-center sm:justify-between">
              <Link href="/seller/dashboard/products" className="inline-flex h-12 items-center justify-center rounded-full border border-line px-6 text-sm font-semibold text-ink transition-colors hover:bg-bg">Cancel</Link>
              <button type="submit" className="inline-flex h-12 items-center justify-center rounded-full bg-accent px-7 text-sm font-semibold text-on-accent shadow-sm transition-all hover:-translate-y-0.5 hover:bg-accent-hover hover:shadow-md">Submit product for review <span aria-hidden="true" className="ml-2">→</span></button>
            </div>
          </form>

          <aside className="space-y-4 lg:sticky lg:top-24">
            <section className="rounded-2xl border border-line bg-surface p-5">
              <div className="flex items-center gap-2">
                <span className="flex size-8 items-center justify-center rounded-lg bg-accent/10 text-accent" aria-hidden="true">✓</span>
                <h2 className="font-display text-lg font-semibold text-heading">Listing checklist</h2>
              </div>
              <ul className="mt-4 space-y-3 text-sm leading-5 text-muted">
                <li className="flex gap-2"><span className="text-accent">•</span><span>Use a clear, customer-friendly product name.</span></li>
                <li className="flex gap-2"><span className="text-accent">•</span><span>Describe materials, size, condition and craftsmanship.</span></li>
                <li className="flex gap-2"><span className="text-accent">•</span><span>Choose the most accurate category and subcategory.</span></li>
                <li className="flex gap-2"><span className="text-accent">•</span><span>Check the price, currency and available stock.</span></li>
                <li className="flex gap-2"><span className="text-accent">•</span><span>Upload sharp photos with the product clearly visible.</span></li>
              </ul>
            </section>
            <section className="rounded-2xl border border-accent/20 bg-accent/5 p-5">
              <p className="text-xs font-bold uppercase tracking-[0.16em] text-accent">What happens next?</p>
              <h2 className="mt-2 font-display text-lg font-semibold text-heading">Review before publishing</h2>
              <p className="mt-2 text-sm leading-6 text-muted">Your listing enters the MUDAY review queue after submission. It remains hidden from customers until approved.</p>
            </section>
            <p className="px-1 text-xs leading-5 text-muted">You can return to your product list at any time. Only submit listings you are authorised and able to fulfil.</p>
          </aside>
        </div>
      </main>
      <SiteFooter />
    </>
  );
}
