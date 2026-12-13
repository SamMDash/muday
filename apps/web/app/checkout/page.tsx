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

  const [{ data: profile }, { data: address }] = await Promise.all([
    supabase.from('profiles').select('name, phone').eq('id', user.id).maybeSingle(),
    supabase
      .from('addresses')
      .select('full_name, phone_number, address_line1, city')
      .eq('user_id', user.id)
      .eq('is_default', true)
      .maybeSingle(),
  ]);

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
            fullName: address?.full_name ?? profile?.name ?? '',
            phone: address?.phone_number ?? profile?.phone ?? '',
            address: address?.address_line1 ?? '',
            city: address?.city ?? 'Addis Ababa',
          }}
        />
      </main>
      <SiteFooter />
    </>
  );
}
