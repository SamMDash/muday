'use client';

import Link from 'next/link';
import { useEffect, useState } from 'react';
import { usePathname } from 'next/navigation';
import { CATEGORIES } from '@/lib/catalogue';

const ACCOUNT_LINKS = [
  { href: '/account', label: 'My account' },
  { href: '/orders', label: 'My orders' },
  { href: '/wishlist', label: 'Wishlist' },
  { href: '/cart', label: 'My bag' },
];

const SERVICE_LINKS = [
  { href: '/sellers', label: 'Makers' },
  { href: '/seller', label: 'Sell on MUDAY' },
  { href: '/help', label: 'Help centre' },
  { href: '/size-guide', label: 'Size guide' },
  { href: '/about', label: 'About MUDAY' },
];

export function MobileMenu({ signedIn }: { signedIn: boolean }) {
  const [open, setOpen] = useState(false);
  const pathname = usePathname();

  useEffect(() => setOpen(false), [pathname]);

  useEffect(() => {
    if (!open) return;
    const onKey = (event: KeyboardEvent) => {
      if (event.key === 'Escape') setOpen(false);
    };
    document.addEventListener('keydown', onKey);
    document.body.style.overflow = 'hidden';
    return () => {
      document.removeEventListener('keydown', onKey);
      document.body.style.overflow = '';
    };
  }, [open]);

  return (
    <>
      <button
        type="button"
        onClick={() => setOpen(true)}
        aria-label="Open menu"
        aria-expanded={open}
        className="grid size-11 place-items-center rounded-full text-ink transition-colors hover:bg-surface-variant md:hidden"
      >
        <svg
          className="size-5"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth="1.75"
          strokeLinecap="round"
          aria-hidden="true"
        >
          <path d="M4 7h16M4 12h16M4 17h10" />
        </svg>
      </button>

      {open && (
        <div className="fixed inset-0 z-[60] md:hidden">
          <button
            type="button"
            aria-label="Close menu"
            onClick={() => setOpen(false)}
            className="absolute inset-0 bg-ink/40 backdrop-blur-[2px]"
          />
          <div
            role="dialog"
            aria-modal="true"
            aria-label="Site menu"
            className="absolute inset-y-0 left-0 flex w-[86%] max-w-[340px] flex-col overflow-y-auto bg-bg shadow-[var(--shadow-lg)]"
          >
            <div className="flex items-center justify-between border-b border-line-light px-5 py-4">
              <span className="font-display text-xl tracking-tight text-heading">MUDAY</span>
              <button
                type="button"
                onClick={() => setOpen(false)}
                aria-label="Close menu"
                className="grid size-11 place-items-center rounded-full text-ink hover:bg-surface-variant"
              >
                <svg
                  className="size-5"
                  viewBox="0 0 24 24"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="1.75"
                  strokeLinecap="round"
                  aria-hidden="true"
                >
                  <path d="M6 6l12 12M18 6L6 18" />
                </svg>
              </button>
            </div>

            <nav aria-label="Crafts" className="border-b border-line-light px-3 py-3">
              <p className="px-2 pb-2 text-[11px] font-semibold uppercase tracking-[0.14em] text-muted-2">
                Shop by craft
              </p>
              {CATEGORIES.map((category) => (
                <Link
                  key={category.slug}
                  href={`/products/${category.slug}`}
                  className="flex min-h-11 items-center rounded-[var(--radius-sm)] px-3 text-[15px] text-ink hover:bg-surface-variant"
                >
                  {category.label}
                </Link>
              ))}
            </nav>

            <nav aria-label="Account" className="border-b border-line-light px-3 py-3">
              <p className="px-2 pb-2 text-[11px] font-semibold uppercase tracking-[0.14em] text-muted-2">
                {signedIn ? 'Your account' : 'Get started'}
              </p>
              {(signedIn ? ACCOUNT_LINKS : [{ href: '/login', label: 'Sign in' }, ...ACCOUNT_LINKS.slice(1)]).map(
                (link) => (
                  <Link
                    key={link.href}
                    href={link.href}
                    className="flex min-h-11 items-center rounded-[var(--radius-sm)] px-3 text-[15px] text-ink hover:bg-surface-variant"
                  >
                    {link.label}
                  </Link>
                ),
              )}
            </nav>

            <nav aria-label="Service" className="px-3 py-3">
              {SERVICE_LINKS.map((link) => (
                <Link
                  key={link.href}
                  href={link.href}
                  className="flex min-h-11 items-center rounded-[var(--radius-sm)] px-3 text-[15px] text-muted hover:bg-surface-variant hover:text-ink"
                >
                  {link.label}
                </Link>
              ))}
            </nav>

            <p className="mt-auto px-5 py-5 text-xs leading-relaxed text-muted-2">
              Free delivery in Addis Ababa over 5,000 ETB. Prices in Ethiopian Birr.
            </p>
          </div>
        </div>
      )}
    </>
  );
}
