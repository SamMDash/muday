import type { Metadata } from 'next';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { CheckoutForm } from '@/components/checkout-form';
import { canAccessFullBuyerExperience } from '@/lib/membership';

export const metadata: Metadata = {
  title: 'Checkout',
  robots: { index: false, follow: false },
};

export default async function CheckoutPage({
  searchParams,
}: {
  searchParams: Promise<{ error?: string }>;
}) {
  const { error } = await searchParams;
  const cardPaymentsEnabled =
    process.env.PRODUCT_PAYMENTS_ENABLED === 'true' &&
    process.env.STRIPE_ENABLED === 'true';
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();

  if (!user) {
    redirect('/login?next=/checkout');
  }
  if (!(await canAccessFullBuyerExperience(supabase, user.id))) {
    redirect('/membership-required?next=/checkout');
  }

  const [{ data: profile }, { data: addresses }] = await Promise.all([
    supabase.from('profiles').select('name, phone_number').eq('id', user.id).maybeSingle(),
    supabase
      .from('addresses')
      .select('id, full_name, phone_number, address_line1, address_line2, city, state, postal_code, is_default')
      .eq('user_id', user.id)
      .order('is_default', { ascending: false })
      .order('created_at', { ascending: true }),
  ]);
  const savedAddresses = addresses ?? [];
  const defaultAddress = savedAddresses.find((address) => address.is_default) ?? savedAddresses[0] ?? null;

  return (
    <>
      <SiteHeader userEmail={user.email ?? null} />
      <main id="main" className="container-page checkout-page py-10 lg:py-14">
        <h1 className="checkout-page__title font-display text-[32px] tracking-tight text-heading sm:text-[38px]">
          Checkout
        </h1>
        <p className="mt-1 text-sm text-muted">
          Signed in as {user.email}. We&apos;ll keep your details for next time.
        </p>
        <CheckoutForm
          cardPaymentsEnabled={cardPaymentsEnabled}
          error={error ?? null}
          defaults={{
            fullName: defaultAddress?.full_name ?? profile?.name ?? '',
            phone: defaultAddress?.phone_number ?? profile?.phone_number ?? '',
            address: defaultAddress?.address_line1 ?? '',
            address2: defaultAddress?.address_line2 ?? '',
            postalCode: defaultAddress?.postal_code ?? '',
            city: defaultAddress?.city ?? 'Addis Ababa',
            region: defaultAddress?.state ?? '',
          }}
          addresses={savedAddresses}
        />
      </main>
      <SiteFooter />
    </>
  );
}
