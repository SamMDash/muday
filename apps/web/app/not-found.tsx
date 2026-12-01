import Link from 'next/link';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';

export default function NotFound() {
  return (
    <>
      <SiteHeader userEmail={null} />
      <main id="main" className="container-page grid min-h-[60vh] place-items-center py-16 text-center">
        <div className="max-w-md">
          <p className="font-display text-[64px] leading-none text-accent-soft">404</p>
          <h1 className="mt-2 font-display text-[32px] tracking-tight text-heading">
            This page has wandered off
          </h1>
          <p className="mt-3 text-sm leading-relaxed text-muted">
            The link may be old, or the piece may have sold out and moved on. The
            catalogue is a good place to pick up again.
          </p>
          <div className="mt-7 flex flex-wrap justify-center gap-3">
            <Link
              href="/products"
              className="h-11 rounded-full bg-accent px-6 text-sm font-semibold leading-[44px] text-on-accent hover:bg-accent-hover"
            >
              Browse the catalogue
            </Link>
            <Link
              href="/"
              className="h-11 rounded-full border border-line px-6 text-sm font-semibold leading-[44px] text-ink hover:border-ink"
            >
              Back home
            </Link>
          </div>
        </div>
      </main>
      <SiteFooter />
    </>
  );
}
