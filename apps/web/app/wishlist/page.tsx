import type { Metadata } from 'next';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { WishlistView } from '@/components/wishlist-view';
import { getViewer } from '@/lib/auth';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { canAccessFullBuyerExperience } from '@/lib/membership';

export const metadata: Metadata = {
  title: 'Saved pieces',
  description: 'The MUDAY pieces you saved for later.',
  robots: { index: false, follow: false },
};

export default async function WishlistPage() {
  const user = await getViewer();
  if (user) {
    const supabase = await createClient();
    if (!(await canAccessFullBuyerExperience(supabase, user.id))) {
      redirect('/membership-required?next=/wishlist');
    }
  }

  return (
    <>
      <SiteHeader userEmail={user?.email ?? null} />
      <main id="main" className="container-page py-10 lg:py-14">
        <p className="text-[12px] font-semibold uppercase tracking-[0.18em] text-accent">
          Wishlist
        </p>
        <h1 className="mt-2 font-display text-[32px] tracking-tight text-heading sm:text-[38px]">
          Saved pieces
        </h1>
        <WishlistView />
      </main>
      <SiteFooter />
    </>
  );
}
