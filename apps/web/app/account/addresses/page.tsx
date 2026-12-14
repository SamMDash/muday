import type { Metadata } from 'next';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { deleteAddress, makeDefault, saveAddress } from './actions';

export const metadata: Metadata = {
  title: 'Addresses',
  robots: { index: false, follow: false },
};

const fieldClass =
  'h-12 w-full rounded-[var(--radius-sm)] border border-line bg-surface px-4 text-sm text-ink placeholder:text-muted-2 transition-colors focus:border-accent focus:outline-none focus:ring-2 focus:ring-accent/15';

export default async function AddressesPage({
  searchParams,
}: {
  searchParams: Promise<{ saved?: string; deleted?: string; error?: string }>;
}) {
  const { saved, deleted, error } = await searchParams;
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=/account/addresses');

  const { data: addresses } = await supabase
    .from('addresses')
    .select('id, full_name, phone_number, address_line1, address_line2, city, state, postal_code, country, is_default')
    .eq('user_id', user.id)
    .order('is_default', { ascending: false })
    .order('created_at', { ascending: true });

  return (
    <>
      <SiteHeader userEmail={user.email ?? null} />
      <main id="main" className="account-page container-page py-10 lg:py-14">
        <nav aria-label="Breadcrumb" className="text-sm text-muted">
          <Link href="/account" className="hover:text-accent">Account</Link>
          <span aria-hidden="true"> / </span>
          <span className="text-ink">Addresses</span>
        </nav>
        <h1 className="mt-3 font-display text-[32px] tracking-tight text-heading sm:text-[38px]">
          Delivery addresses
        </h1>
        <p className="mt-2 max-w-xl text-sm leading-relaxed text-muted">Keep your delivery details organised and choose which address to use by default.</p>

        {saved && (
          <p role="status" className="mt-5 rounded-[var(--radius-sm)] bg-success-soft px-4 py-3 text-sm text-success">
            Address saved.
          </p>
        )}
        {deleted && (
          <p role="status" className="mt-5 rounded-[var(--radius-sm)] bg-surface-variant px-4 py-3 text-sm text-ink">
            Address removed.
          </p>
        )}
        {error && (
          <p role="alert" className="mt-5 rounded-[var(--radius-sm)] bg-danger-soft px-4 py-3 text-sm text-danger">
            {error}
          </p>
        )}

        <div className="mt-8 grid gap-8 lg:grid-cols-[1fr_1fr] lg:gap-12">
          <div className="space-y-4">
            {!addresses || addresses.length === 0 ? (
              <div className="rounded-[var(--radius)] border border-dashed border-line p-8 text-center">
                <p className="text-sm text-muted">
                  No saved addresses yet. Add an address using the form to get started.
                </p>
              </div>
            ) : (
              addresses.map((address) => (
                <article
                  key={address.id}
                  className="address-card rounded-[var(--radius)] border border-line bg-surface p-5 transition-all duration-200 hover:border-accent/35 hover:shadow-[0_10px_28px_rgba(45,31,20,0.05)]"
                >
                  <div className="flex items-start justify-between gap-3">
                    <div>
                      <p className="flex items-center gap-2 text-sm font-semibold text-heading">
                        {address.full_name}
                        {address.is_default && (
                          <span className="rounded-full bg-accent-soft px-2 py-0.5 text-[10px] font-semibold uppercase tracking-wide text-accent">
                            Default
                          </span>
                        )}
                      </p>
                      <address className="mt-1 space-y-0.5 text-sm not-italic text-muted">
                        <p>{address.address_line1}</p>
                        {address.address_line2 && <p>{address.address_line2}</p>}
                        <p>{address.city}{address.state ? `, ${address.state}` : ''} {address.postal_code && address.postal_code !== '0000' ? address.postal_code : ''}</p>
                        <p>{address.country || 'Ethiopia'}</p>
                        <p className="tnum">{address.phone_number}</p>
                      </address>
                    </div>
                  </div>
                  <div className="mt-4 flex flex-wrap gap-2">
                    {!address.is_default && (
                      <form action={makeDefault}>
                        <input type="hidden" name="id" value={address.id} />
                        <button className="h-9 rounded-full border border-line px-4 text-xs font-semibold text-ink transition-colors hover:border-accent hover:text-accent">
                          Make default
                        </button>
                      </form>
                    )}
                    <form action={deleteAddress}>
                      <input type="hidden" name="id" value={address.id} />
                      <button className="h-9 rounded-full border border-line px-4 text-xs font-semibold text-danger transition-colors hover:border-danger/40 hover:bg-danger-soft">
                        Remove
                      </button>
                    </form>
                  </div>
                  <details className="mt-4 border-t border-line-light pt-3">
                    <summary className="cursor-pointer text-xs font-semibold text-accent hover:underline">Edit address details</summary>
                    <form action={saveAddress} className="mt-4 grid gap-3 sm:grid-cols-2">
                      <input type="hidden" name="id" value={address.id} />
                      <label className="text-xs font-semibold text-muted sm:col-span-2">Full name
                        <input name="fullName" required defaultValue={address.full_name} className={fieldClass} />
                      </label>
                      <label className="text-xs font-semibold text-muted">Phone
                        <input name="phone" type="tel" required defaultValue={address.phone_number} className={fieldClass} />
                      </label>
                      <label className="text-xs font-semibold text-muted">City
                        <input name="city" required defaultValue={address.city} className={fieldClass} />
                      </label>
                      <label className="text-xs font-semibold text-muted">Region
                        <input name="region" required defaultValue={address.state ?? ''} placeholder="e.g. Amhara" className={fieldClass} />
                      </label>
                      <label className="text-xs font-semibold text-muted">Postal code
                        <input name="postalCode" defaultValue={address.postal_code === '0000' ? '' : address.postal_code ?? ''} className={fieldClass} />
                      </label>
                      <label className="text-xs font-semibold text-muted sm:col-span-2">Street address
                        <input name="address" required defaultValue={address.address_line1} className={fieldClass} />
                      </label>
                      <label className="text-xs font-semibold text-muted sm:col-span-2">Apartment, suite (optional)
                        <input name="address2" defaultValue={address.address_line2 ?? ''} className={fieldClass} />
                      </label>
                      <label className="flex items-center gap-2 text-xs font-medium text-ink sm:col-span-2">
                        <input type="checkbox" name="isDefault" defaultChecked={address.is_default} className="accent-[var(--accent)]" />
                        Use as my default delivery address
                      </label>
                      <button type="submit" className="h-10 rounded-full bg-accent px-4 text-xs font-semibold text-on-accent hover:bg-accent-hover sm:col-span-2">Save address changes</button>
                    </form>
                  </details>
                </article>
              ))
            )}
          </div>

          <section className="account-panel h-fit rounded-[var(--radius)] border border-line bg-surface p-6 lg:sticky lg:top-24">
            <h2 className="text-[13px] font-semibold uppercase tracking-[0.14em] text-heading">
              Add an address
            </h2>
            <form action={saveAddress} className="mt-4 grid gap-4 sm:grid-cols-2">
              <div className="sm:col-span-2">
                <label htmlFor="fullName" className="mb-1.5 block text-[13px] font-medium text-ink">
                  Full name
                </label>
                <input id="fullName" name="fullName" required autoComplete="name" className={fieldClass} />
              </div>
              <div>
                <label htmlFor="phone" className="mb-1.5 block text-[13px] font-medium text-ink">
                  Phone
                </label>
                <input id="phone" name="phone" type="tel" required autoComplete="tel" className={fieldClass} />
              </div>
              <div>
                <label htmlFor="city" className="mb-1.5 block text-[13px] font-medium text-ink">
                  City
                </label>
                <input id="city" name="city" required autoComplete="address-level2" defaultValue="Addis Ababa" className={fieldClass} />
              </div>
              <div>
                <label htmlFor="region" className="mb-1.5 block text-[13px] font-medium text-ink">
                  Region
                </label>
                <input id="region" name="region" required autoComplete="address-level1" placeholder="e.g. Amhara" className={fieldClass} />
              </div>
              <div>
                <label htmlFor="postalCode" className="mb-1.5 block text-[13px] font-medium text-ink">
                  Postal code <span className="font-normal text-muted-2">(optional)</span>
                </label>
                <input id="postalCode" name="postalCode" autoComplete="postal-code" className={fieldClass} />
              </div>
              <div className="sm:col-span-2">
                <label htmlFor="address" className="mb-1.5 block text-[13px] font-medium text-ink">
                  Street address
                </label>
                <input id="address" name="address" required autoComplete="address-line1" className={fieldClass} />
              </div>
              <div className="sm:col-span-2">
                <label htmlFor="address2" className="mb-1.5 block text-[13px] font-medium text-ink">
                  Apartment, suite <span className="font-normal text-muted-2">(optional)</span>
                </label>
                <input id="address2" name="address2" autoComplete="address-line2" className={fieldClass} />
              </div>
              <label className="flex items-center gap-2 text-sm text-ink sm:col-span-2">
                <input type="checkbox" name="isDefault" className="accent-[var(--accent)]" />
                Use as my default delivery address
              </label>
              <button
                type="submit"
                className="h-12 rounded-full bg-accent text-sm font-semibold text-on-accent hover:bg-accent-hover sm:col-span-2"
              >
                Save address
              </button>
            </form>
          </section>
        </div>
      </main>
      <SiteFooter />
    </>
  );
}
