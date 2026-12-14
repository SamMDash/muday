import type { Metadata } from 'next';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { CATEGORIES } from '@/lib/catalogue';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { updateSellerProfile } from './actions';

export const metadata: Metadata = {
  title: 'Shop profile settings',
  robots: { index: false, follow: false },
};

const fieldClass = 'mt-1.5 h-12 w-full rounded-[var(--radius-sm)] border border-line bg-surface px-4 text-sm text-ink placeholder:text-muted-2 focus:border-accent focus:outline-none focus-visible:ring-2 focus-visible:ring-accent/20';

export default async function SellerProfileSettingsPage({
  searchParams,
}: {
  searchParams: Promise<{ error?: string; updated?: string }>;
}) {
  const params = await searchParams;
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=%2Fseller%2Fdashboard%2Fprofile');

  const [{ data: profile }, { data: shop }] = await Promise.all([
    supabase.from('profiles').select('role').eq('id', user.id).maybeSingle(),
    supabase.from('seller_profiles').select('shop_name, business_category, business_description, business_address, established_year, specialties, business_images, logo_url, website, social_media, approval_status').eq('id', user.id).maybeSingle(),
  ]);
  if (profile?.role !== 'seller' || !shop) redirect('/seller');

  const address = shop.business_address && typeof shop.business_address === 'object'
    ? shop.business_address as Record<string, unknown>
    : {};
  const social = shop.social_media && typeof shop.social_media === 'object'
    ? shop.social_media as Record<string, unknown>
    : {};
  const images = Array.isArray(shop.business_images)
    ? shop.business_images.filter((value): value is string => typeof value === 'string')
    : [];
  const specialties = Array.isArray(shop.specialties) ? shop.specialties.join(', ') : '';

  return (
    <>
      <SiteHeader userEmail={user.email ?? null} />
      <main id="main" className="container-page max-w-4xl py-10 lg:py-14">
        <div className="flex flex-wrap items-end justify-between gap-4">
          <div>
            <p className="text-[11px] font-semibold uppercase tracking-[0.2em] text-accent">SELLER SPACE</p>
            <h1 className="mt-2 font-display text-[32px] tracking-tight text-heading sm:text-[38px]">Shop profile</h1>
            <p className="mt-2 text-sm text-muted">Keep your storefront identity, story and contact details accurate.</p>
          </div>
          <Link href="/seller/dashboard" className="text-sm font-semibold text-accent hover:underline">Back to dashboard</Link>
        </div>

        {params.updated && <p role="status" className="mt-6 rounded-[var(--radius-sm)] bg-success-soft px-4 py-3 text-sm text-success">Your shop profile has been updated.</p>}
        {params.error && <p role="alert" className="mt-6 rounded-[var(--radius-sm)] bg-danger-soft px-4 py-3 text-sm text-danger">{params.error}</p>}
        {shop.approval_status !== 'approved' && (
          <p className="mt-6 rounded-[var(--radius-sm)] bg-warning-soft px-4 py-3 text-sm leading-6 text-warning">
            Your application is still under review. You can update your information, but changes do not approve or verify your seller account.
          </p>
        )}

        <form action={updateSellerProfile} encType="multipart/form-data" className="mt-7 space-y-6">
          <section className="rounded-[var(--radius)] border border-line bg-surface p-5 sm:p-7">
            <h2 className="font-display text-xl text-heading">Shop identity</h2>
            <div className="mt-5 grid gap-4 sm:grid-cols-2">
              <label className="block text-sm font-medium text-ink">Shop name *
                <input name="shopName" required maxLength={80} defaultValue={shop.shop_name ?? ''} className={fieldClass} />
              </label>
              <label className="block text-sm font-medium text-ink">Main category *
                <select name="businessCategory" required defaultValue={shop.business_category ?? ''} className={fieldClass}>
                  <option value="" disabled>Select a category</option>
                  {CATEGORIES.map((category) => <option key={category.code} value={category.code}>{category.label}</option>)}
                </select>
              </label>
              <label className="block text-sm font-medium text-ink sm:col-span-2">About your shop *
                <textarea name="businessDescription" required minLength={30} maxLength={1200} rows={5} defaultValue={shop.business_description ?? ''} className="mt-1.5 w-full rounded-[var(--radius-sm)] border border-line bg-surface px-4 py-3 text-sm text-ink focus:border-accent focus:outline-none focus-visible:ring-2 focus-visible:ring-accent/20" />
              </label>
              <label className="block text-sm font-medium text-ink">Specialties <span className="font-normal text-muted-2">(comma separated)</span>
                <input name="specialties" defaultValue={specialties} placeholder="Hand embroidery, woven cotton" className={fieldClass} />
              </label>
              <label className="block text-sm font-medium text-ink">Established year
                <input name="establishedYear" type="number" min="1900" max={new Date().getFullYear()} defaultValue={shop.established_year ?? ''} className={fieldClass} />
              </label>
            </div>
          </section>

          <section className="rounded-[var(--radius)] border border-line bg-surface p-5 sm:p-7">
            <h2 className="font-display text-xl text-heading">Shop imagery</h2>
            <p className="mt-2 text-sm leading-6 text-muted">Upload a new logo to replace the current one, add gallery photos, or select existing photos for removal.</p>
            {shop.logo_url && (
              <div className="mt-4 flex items-center gap-4">
                <img src={shop.logo_url} alt="Current shop logo" className="h-16 w-16 rounded-xl border border-line object-cover" />
                <div><p className="text-sm font-semibold text-heading">Current logo</p><p className="mt-1 text-xs text-muted">Choose a new file below to replace it.</p></div>
              </div>
            )}
            <label className="mt-5 block text-sm font-medium text-ink">Replace shop logo
              <input name="logoImage" type="file" accept="image/jpeg,image/png,image/webp,image/avif" className="mt-2 block w-full text-sm text-muted file:mr-3 file:rounded-full file:border-0 file:bg-accent-soft file:px-4 file:py-2.5 file:text-xs file:font-semibold file:text-accent" />
              <span className="mt-1.5 block text-xs text-muted-2">JPG, PNG, WebP or AVIF · up to 4 MB.</span>
            </label>
            {images.length > 0 && (
              <div className="mt-6 grid grid-cols-2 gap-3 sm:grid-cols-3">
                {images.map((url) => (
                  <label key={url} className="overflow-hidden rounded-xl border border-line bg-surface-variant">
                    <img src={url} alt="Shop gallery" className="aspect-[4/3] w-full object-cover" />
                    <span className="flex items-center gap-2 p-3 text-xs text-muted">
                      <input type="checkbox" name="removeBusinessImages" value={url} className="accent-current" />
                      Remove photo
                    </span>
                  </label>
                ))}
              </div>
            )}
            <label className="mt-6 block text-sm font-medium text-ink">Add gallery photos
              <input name="businessImages" type="file" accept="image/jpeg,image/png,image/webp,image/avif" multiple className="mt-2 block w-full text-sm text-muted file:mr-3 file:rounded-full file:border-0 file:bg-accent-soft file:px-4 file:py-2.5 file:text-xs file:font-semibold file:text-accent" />
              <span className="mt-1.5 block text-xs text-muted-2">Up to five new photos per save. Six gallery photos maximum.</span>
            </label>
          </section>

          <section className="rounded-[var(--radius)] border border-line bg-surface p-5 sm:p-7">
            <h2 className="font-display text-xl text-heading">Location and contact</h2>
            <div className="mt-5 grid gap-4 sm:grid-cols-2">
              <label className="block text-sm font-medium text-ink">Business phone *
                <input name="phone" type="tel" required defaultValue={String(address.phone ?? '')} className={fieldClass} />
              </label>
              <label className="block text-sm font-medium text-ink">City *
                <input name="city" required defaultValue={String(address.city ?? '')} className={fieldClass} />
              </label>
              <label className="block text-sm font-medium text-ink">Region *
                <input name="region" required defaultValue={String(address.region ?? '')} className={fieldClass} />
              </label>
              <label className="block text-sm font-medium text-ink">Street / area
                <input name="street" defaultValue={String(address.street ?? '')} className={fieldClass} />
              </label>
              <label className="block text-sm font-medium text-ink sm:col-span-2">Website
                <input name="website" type="url" placeholder="https://" defaultValue={shop.website ?? ''} className={fieldClass} />
              </label>
            </div>
            <div className="mt-5 grid gap-4 sm:grid-cols-3">
              <label className="block text-sm font-medium text-ink">Instagram
                <input name="instagram" defaultValue={String(social.instagram ?? '')} className={fieldClass} />
              </label>
              <label className="block text-sm font-medium text-ink">Facebook
                <input name="facebook" defaultValue={String(social.facebook ?? '')} className={fieldClass} />
              </label>
              <label className="block text-sm font-medium text-ink">Telegram
                <input name="telegram" defaultValue={String(social.telegram ?? '')} className={fieldClass} />
              </label>
            </div>
          </section>

          <div className="flex flex-wrap items-center gap-4">
            <button type="submit" className="inline-flex h-12 items-center rounded-full bg-accent px-7 text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover">Save shop profile</button>
            <Link href="/seller/dashboard" className="text-sm font-medium text-muted hover:text-accent">Cancel</Link>
          </div>
        </form>
      </main>
      <SiteFooter />
    </>
  );
}
