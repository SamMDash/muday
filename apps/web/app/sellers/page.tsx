import type { Metadata } from 'next';
import Image from 'next/image';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { getSellers } from '@/lib/data/sellers';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { getViewer } from '@/lib/auth';
import { StarIcon } from '@/components/icons';

export const metadata: Metadata = {
  title: 'Our makers',
  description:
    'Meet the verified Ethiopian makers and shops selling on MUDAY — habesha dresses, chiffon, leather and home goods.',
};

export default async function SellersPage({
  searchParams,
}: {
  searchParams: Promise<{ shop?: string }>;
}) {
  const { shop } = await searchParams;
  if (shop) redirect(`/sellers/${shop}`);

  const [user, sellers] = await Promise.all([getViewer(), getSellers(48)]);
  const [featured, rest] = [sellers[0], sellers.slice(1)];

  return (
    <>
      <SiteHeader userEmail={user?.email ?? null} />
      <main id="main" className="container-page py-10 lg:py-14">
        <p className="text-[12px] font-semibold uppercase tracking-[0.18em] text-accent">
          Verified makers
        </p>
        <h1 className="mt-2 max-w-2xl font-display text-[32px] leading-tight tracking-tight text-heading sm:text-[42px]">
          The people behind every piece
        </h1>
        <p className="mt-3 max-w-xl text-sm leading-relaxed text-muted">
          Every shop on MUDAY is reviewed by hand before it opens. Browse their
          work, see their ratings and buy straight from the maker.
        </p>

        {featured && (
          <Link
            href={`/sellers/${featured.id}`}
            className="group mt-9 grid gap-6 rounded-[var(--radius)] border border-line bg-surface p-6 transition-colors hover:border-ink/30 sm:grid-cols-[auto_1fr_auto] sm:items-center lg:p-8"
          >
            <span className="relative size-20 shrink-0 overflow-hidden rounded-full bg-accent-soft">
              {featured.logo_url ? (
                <Image src={featured.logo_url} alt={featured.shop_name} fill sizes="80px" className="object-cover" />
              ) : (
                <span className="grid h-full place-items-center font-display text-2xl text-accent">
                  {featured.shop_name.charAt(0).toUpperCase()}
                </span>
              )}
            </span>
            <span>
              <span className="text-[11px] font-semibold uppercase tracking-[0.16em] text-accent">
                Maker spotlight
              </span>
              <span className="mt-1 block font-display text-2xl leading-tight text-heading group-hover:text-accent">
                {featured.shop_name}
              </span>
              <span className="mt-1.5 flex items-center gap-1.5 text-xs text-muted">
                {featured.rating ? (
                  <>
                    <StarIcon className="size-3 text-gold" />
                    <span className="tnum">{Number(featured.rating).toFixed(1)}</span>
                    <span>·</span>
                  </>
                ) : null}
                <span className="tnum">{featured.total_sales ?? 0} sales</span>
                {featured.specialties?.[0] ? <span>· {featured.specialties[0]}</span> : null}
              </span>
            </span>
            <span className="inline-flex h-11 items-center rounded-full bg-accent-pressed px-5 text-sm font-semibold text-on-accent group-hover:bg-accent">
              Visit shop
            </span>
          </Link>
        )}

        {sellers.length === 0 ? (
          <div className="mt-10 rounded-[var(--radius)] border border-dashed border-line p-10 text-center">
            <p className="text-sm text-muted">
              No shops are listed yet. If you make Ethiopian goods,{' '}
              <Link href="/seller" className="font-semibold text-accent hover:underline">
                apply to sell on MUDAY
              </Link>
              .
            </p>
          </div>
        ) : (
          <ul className="mt-8 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
            {rest.map((seller) => (
              <li key={seller.id}>
                <Link
                  href={`/sellers?shop=${seller.id}`}
                  className="group flex h-full flex-col rounded-[var(--radius)] border border-line bg-surface p-6 transition-colors hover:border-ink/30"
                >
                  <div className="flex items-center gap-4">
                    <span className="relative size-14 shrink-0 overflow-hidden rounded-full bg-accent-soft">
                      {seller.logo_url ? (
                        <Image
                          src={seller.logo_url}
                          alt={seller.shop_name}
                          fill
                          sizes="56px"
                          className="object-cover"
                        />
                      ) : (
                        <span className="grid h-full place-items-center font-display text-xl text-accent">
                          {seller.shop_name.charAt(0).toUpperCase()}
                        </span>
                      )}
                    </span>
                    <div className="min-w-0">
                      <h2 className="truncate text-[15px] font-semibold text-heading group-hover:text-accent">
                        {seller.shop_name}
                      </h2>
                      <p className="mt-0.5 flex items-center gap-1.5 text-xs text-muted">
                        {seller.rating ? (
                          <>
                            <StarIcon className="size-3 text-gold" />
                            <span className="tnum">{Number(seller.rating).toFixed(1)}</span>
                            <span>·</span>
                          </>
                        ) : null}
                        <span className="tnum">{seller.total_sales ?? 0} sales</span>
                      </p>
                    </div>
                  </div>

                  {seller.business_description && (
                    <p className="mt-4 line-clamp-3 text-sm leading-relaxed text-muted">
                      {seller.business_description}
                    </p>
                  )}

                  <div className="mt-auto flex flex-wrap gap-1.5 pt-4">
                    {(seller.specialties ?? []).slice(0, 3).map((specialty) => (
                      <span
                        key={specialty}
                        className="rounded-full bg-surface-variant px-2.5 py-1 text-[11px] font-medium text-muted"
                      >
                        {specialty}
                      </span>
                    ))}
                  </div>
                </Link>
              </li>
            ))}
          </ul>
        )}

        <div className="mt-12 rounded-[var(--radius)] bg-accent-soft p-8 text-center">
          <h2 className="font-display text-2xl text-heading">Make something worth selling?</h2>
          <p className="mx-auto mt-2 max-w-md text-sm text-muted">
            Open your shop in a few minutes. No listing fees for your first month.
          </p>
          <Link
            href="/seller"
            className="mt-5 inline-flex h-11 items-center rounded-full bg-accent px-6 text-sm font-semibold text-on-accent hover:bg-accent-hover"
          >
            Become a seller
          </Link>
        </div>
      </main>
      <SiteFooter />
    </>
  );
}
