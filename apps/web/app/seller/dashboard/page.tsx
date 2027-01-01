import type { Metadata } from 'next';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { money } from '@/lib/catalogue';

export const metadata: Metadata = { title: 'Seller dashboard', robots: { index: false, follow: false } };

export default async function SellerDashboardPage() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=/seller/dashboard');
  const [{ data: profile }, { data: shop, error: shopError }, { data: products, error: productsError }, { count: productCount, error: productCountError }] = await Promise.all([
    supabase.from('profiles').select('name, role').eq('id', user.id).maybeSingle(),
    supabase.from('seller_profiles').select('shop_name, approval_status, is_verified').eq('id', user.id).maybeSingle(),
    supabase.from('products').select('id, name, price, currency, status, listing_state, availability_status, count_in_stock, thumbnail_url, created_at').eq('seller_id', user.id).order('created_at', { ascending: false }).limit(8),
    supabase.from('products').select('id', { count: 'exact', head: true }).eq('seller_id', user.id),
  ]);
  if (profile?.role !== 'seller' || !shop) redirect('/seller');
  const approval = shop.approval_status ?? 'pending';
  const verified = shop.is_verified === true || approval === 'approved';
  const hasQueryError = Boolean(shopError || productsError || productCountError);

  return (
    <>
      <SiteHeader userEmail={user.email ?? null} />
      <main id="main" className="container-page py-10 lg:py-14">
        <div className="flex flex-wrap items-end justify-between gap-5">
          <div>
            <p className="text-[11px] font-semibold uppercase tracking-[0.2em] text-accent">MUDAY · SELLER SPACE</p>
            <h1 className="mt-2 font-display text-[32px] tracking-tight text-heading sm:text-[40px]">Seller dashboard</h1>
            <p className="mt-2 text-sm text-muted">Welcome back, {profile.name || shop.shop_name}.</p>
          </div>
          <Link href="/seller" className="text-sm font-semibold text-accent hover:underline">Seller resources</Link>
        </div>
        {hasQueryError && <p role="status" className="mt-6 rounded-[var(--radius-sm)] border border-warning/20 bg-warning-soft px-4 py-3 text-sm text-warning">Some dashboard information could not be loaded. Refresh the page or contact seller support if the issue continues.</p>}

        <section className="mt-8 rounded-[var(--radius)] border border-line bg-surface p-5 sm:p-6">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div>
              <p className="text-xs font-semibold uppercase tracking-[0.14em] text-muted">Your storefront</p>
              <h2 className="mt-1 font-display text-2xl text-heading">{shop.shop_name}</h2>
            </div>
            <div className="flex flex-wrap items-center gap-3">
              <Link href="/seller/dashboard/profile" className="rounded-full border border-line px-4 py-2 text-xs font-semibold text-heading transition-colors hover:border-accent hover:text-accent">Edit shop profile</Link>
              <span className={`rounded-full px-3 py-1.5 text-xs font-semibold ${verified ? 'bg-success-soft text-success' : approval === 'rejected' ? 'bg-danger-soft text-danger' : 'bg-warning-soft text-warning'}`}>
                {verified ? 'Verified seller' : approval === 'rejected' ? 'Application needs attention' : 'Pending review'}
              </span>
            </div>
          </div>
          <p className="mt-3 max-w-2xl text-sm leading-6 text-muted">
            {verified ? 'Your shop is approved. Keep your product information, photos, prices and availability accurate so buyers can contact you directly.' : approval === 'rejected' ? 'Your application was not approved. Contact seller support for clarification and next steps.' : 'Your application is under review. You can prepare your shop profile; product submissions open after approval.'}
          </p>
          {approval === 'rejected' && <a href="mailto:sellers@muday.et" className="mt-4 inline-flex text-sm font-semibold text-accent hover:underline">Contact seller support</a>}
        </section>

        <section className="mt-6 grid gap-4 sm:grid-cols-2 xl:grid-cols-3">
          <div className="rounded-[var(--radius)] border border-line bg-surface p-5">
            <p className="text-xs font-semibold uppercase tracking-[0.12em] text-muted">Your listings</p>
            <p className="tnum mt-3 font-display text-2xl text-heading">{productCount ?? products?.length ?? 0}</p>
            <p className="mt-1 text-xs text-muted-2">Products in your shop</p>
          </div>
          <div className="rounded-[var(--radius)] border border-line bg-surface p-5">
            <p className="text-xs font-semibold uppercase tracking-[0.12em] text-muted">Marketplace model</p>
            <p className="mt-3 font-display text-xl text-heading">Direct contact</p>
            <p className="mt-1 text-xs text-muted-2">Buyers arrange exchange with you</p>
          </div>
          <div className="rounded-[var(--radius)] border border-line bg-surface p-5">
            <p className="text-xs font-semibold uppercase tracking-[0.12em] text-muted">Seller status</p>
            <p className="mt-3 font-display text-xl text-heading">{verified ? 'Approved' : approval === 'rejected' ? 'Needs attention' : 'Under review'}</p>
            <p className="mt-1 text-xs text-muted-2">Marketplace verification</p>
          </div>
        </section>

        <section className="mt-8 overflow-hidden rounded-[var(--radius)] border border-line bg-surface">
          <div className="flex flex-wrap items-center justify-between gap-3 border-b border-line-light px-5 py-4">
            <div>
              <h2 className="font-semibold text-heading">Your products</h2>
              <p className="mt-0.5 text-xs text-muted">Most recently updated listings</p>
            </div>
            <div className="flex gap-3">
              {verified && <Link href="/seller/dashboard/products/create" className="text-xs font-semibold text-accent hover:underline">Add product</Link>}
              <Link href="/seller/dashboard/products" className="text-xs font-semibold text-accent hover:underline">Manage products</Link>
            </div>
          </div>
          {!products?.length ? (
            <div className="px-5 py-10 text-center">
              <p className="text-sm text-muted">No products are listed yet.</p>
              <p className="mt-1 text-xs text-muted-2">{verified ? 'Create your first listing from the web portal or MUDAY app.' : 'Product submissions unlock after your seller application is approved.'}</p>
            </div>
          ) : (
            <ul className="divide-y divide-line-light">
              {products.map((product) => (
                <li key={product.id} className="flex items-center justify-between gap-4 px-5 py-4">
                  <div className="min-w-0">
                    <p className="truncate text-sm font-medium text-ink">{product.name}</p>
                    <p className="mt-1 text-xs text-muted">{product.availability_status === 'sold' ? 'Sold' : product.availability_status === 'out_of_stock' ? 'Out of stock' : product.count_in_stock == null ? 'Quantity unspecified' : `${product.count_in_stock} available`} · {money(Number(product.price), product.currency ?? 'ETB')}</p>
                  </div>
                  <span className={`shrink-0 rounded-full px-2.5 py-1 text-[10px] font-semibold uppercase ${product.status === 'approved' ? 'bg-success-soft text-success' : product.status === 'rejected' ? 'bg-danger-soft text-danger' : 'bg-warning-soft text-warning'}`}>{product.status ?? 'pending'} · {product.listing_state ?? 'active'}</span>
                </li>
              ))}
            </ul>
          )}
        </section>
        <p className="mt-6 text-xs leading-5 text-muted-2">MUDAY provides the marketplace and seller discovery. Buyers contact sellers directly to confirm availability and arrange payment and exchange independently.</p>
      </main>
      <SiteFooter />
    </>
  );
}
