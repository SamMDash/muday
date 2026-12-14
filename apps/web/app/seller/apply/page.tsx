import type { Metadata } from 'next';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { CATEGORIES } from '@/lib/catalogue';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { applyAsSeller } from './actions';

export const metadata: Metadata = {
  title: 'Seller application',
  description: 'Apply for a seller storefront on MUDAY.',
  robots: { index: false, follow: false },
};

const fieldClass = 'h-12 w-full rounded-[var(--radius-sm)] border border-line bg-surface px-4 text-sm text-ink placeholder:text-muted-2 focus:border-accent focus:outline-none focus-visible:ring-2 focus-visible:ring-accent/20';

export default async function SellerApplyPage({
  searchParams,
}: {
  searchParams: Promise<{ error?: string }>;
}) {
  const { error } = await searchParams;
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (user) redirect('/seller/application-submitted?existing=1');

  return (
    <>
      <SiteHeader />
      <main id="main" className="container-page max-w-4xl py-10 lg:py-14">
        <nav aria-label="Breadcrumb" className="text-sm text-muted">
          <Link href="/seller" className="hover:text-accent">Sell on MUDAY</Link>
          <span aria-hidden="true"> / </span>
          <span className="text-ink">Application</span>
        </nav>
        <p className="mt-8 text-[11px] font-semibold uppercase tracking-[0.2em] text-accent">Seller onboarding</p>
        <h1 className="mt-3 max-w-2xl font-display text-[34px] leading-tight tracking-tight text-heading sm:text-[44px]">Introduce your shop.</h1>
        <p className="mt-3 max-w-2xl text-sm leading-7 text-muted">
          Create your seller account and tell us about your business. Your application will be reviewed before your shop and products become publicly available.
        </p>
        {error && <p role="alert" className="mt-6 rounded-[var(--radius-sm)] bg-danger-soft px-4 py-3 text-sm text-danger">{error}</p>}
        <form action={applyAsSeller} encType="multipart/form-data" className="mt-8 space-y-8">
          <section className="rounded-[var(--radius)] border border-line bg-surface p-5 sm:p-7">
            <h2 className="font-display text-xl text-heading">Account details</h2>
            <div className="mt-5 grid gap-4 sm:grid-cols-2">
              <label className="block"><span className="mb-1.5 block text-sm font-medium text-ink">Full name *</span><input name="name" required autoComplete="name" className={fieldClass} /></label>
              <label className="block"><span className="mb-1.5 block text-sm font-medium text-ink">Email address *</span><input name="email" type="email" required autoComplete="email" className={fieldClass} /></label>
              <label className="block"><span className="mb-1.5 block text-sm font-medium text-ink">Password *</span><input name="password" type="password" required minLength={8} autoComplete="new-password" className={fieldClass} /><span className="mt-1 block text-xs text-muted-2">At least 8 characters.</span></label>
              <label className="block"><span className="mb-1.5 block text-sm font-medium text-ink">Business phone *</span><input name="phone" type="tel" required autoComplete="tel" placeholder="+251 9xx xxx xxx" className={fieldClass} /></label>
            </div>
          </section>
          <section className="rounded-[var(--radius)] border border-line bg-surface p-5 sm:p-7">
            <h2 className="font-display text-xl text-heading">Your shop</h2>
            <div className="mt-5 grid gap-4 sm:grid-cols-2">
              <label className="block"><span className="mb-1.5 block text-sm font-medium text-ink">Shop name *</span><input name="shopName" required maxLength={80} className={fieldClass} /></label>
              <label className="block"><span className="mb-1.5 block text-sm font-medium text-ink">Main category *</span><select name="businessCategory" required defaultValue="" className={fieldClass}><option value="" disabled>Select a category</option>{CATEGORIES.map((category) => <option key={category.code} value={category.code}>{category.label}</option>)}</select></label>
              <label className="block sm:col-span-2"><span className="mb-1.5 block text-sm font-medium text-ink">About your shop *</span><textarea name="businessDescription" required minLength={30} maxLength={1200} rows={5} placeholder="What do you make or sell? What makes your work distinctive?" className="w-full rounded-[var(--radius-sm)] border border-line bg-surface px-4 py-3 text-sm text-ink placeholder:text-muted-2 focus:border-accent focus:outline-none focus-visible:ring-2 focus-visible:ring-accent/20" /></label>
              <label className="block sm:col-span-2"><span className="mb-1.5 block text-sm font-medium text-ink">Specialties <span className="font-normal text-muted-2">(optional, comma separated)</span></span><input name="specialties" placeholder="Hand embroidery, woven cotton, leather craft" className={fieldClass} /></label>
              <label className="block"><span className="mb-1.5 block text-sm font-medium text-ink">Established year <span className="font-normal text-muted-2">(optional)</span></span><input name="establishedYear" type="number" min="1900" max={new Date().getFullYear()} placeholder="2020" className={fieldClass} /></label>
              <label className="block"><span className="mb-1.5 block text-sm font-medium text-ink">Website <span className="font-normal text-muted-2">(optional)</span></span><input name="website" type="url" placeholder="https://" className={fieldClass} /></label>
            </div>
          </section>
          <section className="rounded-[var(--radius)] border border-line bg-surface p-5 sm:p-7">
            <h2 className="font-display text-xl text-heading">Shop photography</h2>
            <p className="mt-2 text-sm leading-6 text-muted">Add a recognizable shop logo and a few real photos of your products, workspace or storefront. These help customers understand who they are buying from.</p>
            <div className="mt-5 grid gap-5 sm:grid-cols-2">
              <label className="block">
                <span className="mb-1.5 block text-sm font-medium text-ink">Shop logo <span className="font-normal text-muted-2">(optional)</span></span>
                <input name="logoImage" type="file" accept="image/jpeg,image/png,image/webp,image/avif" className="block w-full text-sm text-muted file:mr-3 file:rounded-full file:border-0 file:bg-accent-soft file:px-4 file:py-2.5 file:text-xs file:font-semibold file:text-accent" />
                <span className="mt-1.5 block text-xs text-muted-2">JPG, PNG, WebP or AVIF · up to 5 MB.</span>
              </label>
              <label className="block">
                <span className="mb-1.5 block text-sm font-medium text-ink">Shop photos <span className="font-normal text-muted-2">(up to 5)</span></span>
                <input name="businessImages" type="file" accept="image/jpeg,image/png,image/webp,image/avif" multiple className="block w-full text-sm text-muted file:mr-3 file:rounded-full file:border-0 file:bg-accent-soft file:px-4 file:py-2.5 file:text-xs file:font-semibold file:text-accent" />
                <span className="mt-1.5 block text-xs text-muted-2">Select up to five photos, each no larger than 5 MB.</span>
              </label>
            </div>
          </section>
          <section className="rounded-[var(--radius)] border border-line bg-surface p-5 sm:p-7">
            <h2 className="font-display text-xl text-heading">Business location</h2>
            <div className="mt-5 grid gap-4 sm:grid-cols-2">
              <label className="block"><span className="mb-1.5 block text-sm font-medium text-ink">City *</span><input name="city" required autoComplete="address-level2" className={fieldClass} /></label>
              <label className="block"><span className="mb-1.5 block text-sm font-medium text-ink">Region *</span><input name="region" required placeholder="e.g. Amhara" className={fieldClass} /></label>
              <label className="block sm:col-span-2"><span className="mb-1.5 block text-sm font-medium text-ink">Street / area <span className="font-normal text-muted-2">(optional)</span></span><input name="street" autoComplete="street-address" className={fieldClass} /></label>
            </div>
          </section>
          <section className="rounded-[var(--radius)] border border-line bg-surface p-5 sm:p-7">
            <h2 className="font-display text-xl text-heading">Social profiles <span className="font-sans text-sm font-normal text-muted-2">(optional)</span></h2>
            <div className="mt-5 grid gap-4 sm:grid-cols-3">
              <label className="block"><span className="mb-1.5 block text-sm font-medium text-ink">Instagram</span><input name="instagram" placeholder="@yourshop" className={fieldClass} /></label>
              <label className="block"><span className="mb-1.5 block text-sm font-medium text-ink">Facebook</span><input name="facebook" placeholder="Page URL" className={fieldClass} /></label>
              <label className="block"><span className="mb-1.5 block text-sm font-medium text-ink">Telegram</span><input name="telegram" placeholder="@yourshop" className={fieldClass} /></label>
            </div>
          </section>
          <div className="rounded-[var(--radius-sm)] bg-accent-soft p-4 text-sm leading-6 text-muted">
            By applying, you confirm that the information is accurate. New seller accounts are marked pending and unverified automatically; approval and verification cannot be granted from this form.
          </div>
          <div className="flex flex-wrap items-center gap-4">
            <button type="submit" className="inline-flex h-12 items-center rounded-full bg-accent px-7 text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent focus-visible:ring-offset-2">Submit seller application</button>
            <Link href="/seller" className="text-sm font-medium text-muted hover:text-accent">Back to seller information</Link>
          </div>
        </form>
      </main>
      <SiteFooter />
    </>
  );
}
