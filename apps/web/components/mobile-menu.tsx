'use client';

import Link from 'next/link';
import { useEffect, useRef, useState } from 'react';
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

const FOCUSABLE = [
  'a[href]',
  'button:not([disabled])',
  'input:not([disabled])',
  'select:not([disabled])',
  'textarea:not([disabled])',
  '[tabindex]:not([tabindex="-1"])',
].join(',');

export function MobileMenu({ signedIn }: { signedIn: boolean }) {
  const [open, setOpen] = useState(false);
  const pathname = usePathname();
  const triggerRef = useRef<HTMLButtonElement>(null);
  const closeRef = useRef<HTMLButtonElement>(null);
  const panelRef = useRef<HTMLDivElement>(null);

  useEffect(() => setOpen(false), [pathname]);

  useEffect(() => {
    if (!open) return;

    const previousOverflow = document.body.style.overflow;
    document.body.style.overflow = 'hidden';
    closeRef.current?.focus();

    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === 'Escape') {
        event.preventDefault();
        setOpen(false);
        return;
      }

      if (event.key !== 'Tab' || !panelRef.current) return;
      const items = Array.from(
        panelRef.current.querySelectorAll<HTMLElement>(FOCUSABLE),
      ).filter((item) => item.offsetParent !== null);

      if (items.length === 0) {
        event.preventDefault();
        return;
      }

      const first = items[0];
      const last = items[items.length - 1];
      if (event.shiftKey && document.activeElement === first) {
        event.preventDefault();
        last.focus();
      } else if (!event.shiftKey && document.activeElement === last) {
        event.preventDefault();
        first.focus();
      }
    };

    document.addEventListener('keydown', onKeyDown);
    return () => {
      document.removeEventListener('keydown', onKeyDown);
      document.body.style.overflow = previousOverflow;
      triggerRef.current?.focus();
    };
  }, [open]);

  const isActive = (href: string) =>
    pathname === href || (href !== '/' && pathname.startsWith(`${href}/`));

  const accountLinks = signedIn
    ? ACCOUNT_LINKS
    : [{ href: '/login', label: 'Sign in' }, ...ACCOUNT_LINKS.slice(1)];

  return (
    <>
      <button
        ref={triggerRef}
        type="button"
        onClick={() => setOpen(true)}
        aria-label="Open menu"
        aria-expanded={open}
        aria-controls="muday-mobile-menu"
        className="grid size-11 place-items-center rounded-full text-ink transition-colors hover:bg-surface-variant focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)] md:hidden"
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
            className="absolute inset-0 bg-[rgba(25,19,15,0.54)] backdrop-blur-[5px]"
          />

          <div
            ref={panelRef}
            id="muday-mobile-menu"
            role="dialog"
            aria-modal="true"
            aria-label="MUDAY navigation"
            className="site-mobile-drawer absolute inset-y-0 left-0 flex w-[min(88%,380px)] flex-col overflow-y-auto overscroll-contain border-r border-line-light shadow-[var(--shadow-2)]"
          >
            <div className="site-mobile-drawer__brand relative flex min-h-[104px] items-center justify-between px-5 py-5">
              <Link
                href="/"
                onClick={() => setOpen(false)}
                className="group inline-flex flex-col"
                aria-label="MUDAY home"
              >
                <span className="font-display text-[27px] leading-none tracking-[0.16em] text-heading">
                  MUDAY
                </span>
                <span className="mt-2 text-[9px] font-medium uppercase tracking-[0.27em] text-muted">
                  Zemen · Made with meaning
                </span>
              </Link>
              <button
                ref={closeRef}
                type="button"
                onClick={() => setOpen(false)}
                aria-label="Close menu"
                className="grid size-11 place-items-center rounded-full border border-line-light bg-surface/70 text-ink transition-colors hover:bg-surface-variant focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
              >
                <svg
                  className="size-5"
                  viewBox="0 0 24 24"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="1.7"
                  strokeLinecap="round"
                  aria-hidden="true"
                >
                  <path d="M6 6l12 12M18 6L6 18" />
                </svg>
              </button>
              <span aria-hidden="true" className="site-tibeb-rule absolute inset-x-0 bottom-0 h-[12px]" />
            </div>

            <div className="px-5 pb-4 pt-5">
              <p className="text-[10px] font-semibold uppercase tracking-[0.2em] text-muted-2">
                {signedIn ? 'Welcome back' : 'Discover MUDAY'}
              </p>
              <p className="mt-1 font-display text-[21px] leading-snug text-heading">
                {signedIn ? 'Your world of Ethiopian craft.' : 'A world woven with meaning.'}
              </p>
              <p className="mt-1 text-xs leading-relaxed text-muted">
                Explore considered pieces, made by Ethiopian hands.
              </p>
            </div>

            <nav aria-label="Shop by craft" className="border-t border-line-light px-4 py-4">
              <div className="mb-2 flex items-center justify-between px-2">
                <p className="text-[10px] font-semibold uppercase tracking-[0.18em] text-muted-2">
                  Shop by craft
                </p>
                <span className="text-[10px] tracking-[0.12em] text-[var(--accent)]">01 / SHOP</span>
              </div>
              <div className="grid grid-cols-1 gap-1">
                {CATEGORIES.map((category, index) => {
                  const href = `/products/${category.slug}`;
                  const active = isActive(href);
                  return (
                    <Link
                      key={category.slug}
                      href={href}
                      onClick={() => setOpen(false)}
                      aria-current={active ? 'page' : undefined}
                      className={`group flex min-h-12 items-center justify-between rounded-xl px-3 text-[14px] transition-colors focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)] ${
                        active
                          ? 'bg-[var(--accent-soft)] font-semibold text-heading'
                          : 'text-ink hover:bg-surface-variant'
                      }`}
                    >
                      <span>{category.label}</span>
                      <span className="flex items-center gap-3">
                        <span className="text-[10px] tabular-nums text-muted-2">
                          {String(index + 1).padStart(2, '0')}
                        </span>
                        <svg
                          className="size-4 text-muted-2 transition-transform group-hover:translate-x-0.5"
                          viewBox="0 0 24 24"
                          fill="none"
                          stroke="currentColor"
                          strokeWidth="1.6"
                          strokeLinecap="round"
                          strokeLinejoin="round"
                          aria-hidden="true"
                        >
                          <path d="M5 12h14m-6-6 6 6-6 6" />
                        </svg>
                      </span>
                    </Link>
                  );
                })}
              </div>
            </nav>

            <nav aria-label="Account" className="border-t border-line-light px-4 py-4">
              <p className="mb-2 px-2 text-[10px] font-semibold uppercase tracking-[0.18em] text-muted-2">
                {signedIn ? 'Your account' : 'Your MUDAY'}
              </p>
              <div className="grid grid-cols-2 gap-2">
                {accountLinks.map((link) => (
                  <Link
                    key={link.href}
                    href={link.href}
                    onClick={() => setOpen(false)}
                    aria-current={isActive(link.href) ? 'page' : undefined}
                    className={`flex min-h-11 items-center rounded-xl border px-3 text-[13px] transition-colors focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)] ${
                      isActive(link.href)
                        ? 'border-[var(--accent)]/40 bg-[var(--accent-soft)] font-semibold text-heading'
                        : 'border-line-light bg-surface/45 text-ink hover:bg-surface-variant'
                    }`}
                  >
                    {link.label}
                  </Link>
                ))}
              </div>
            </nav>

            <nav aria-label="Information and services" className="border-t border-line-light px-4 py-4">
              <p className="mb-2 px-2 text-[10px] font-semibold uppercase tracking-[0.18em] text-muted-2">
                More from MUDAY
              </p>
              <div className="grid grid-cols-2 gap-x-3 gap-y-1">
                {SERVICE_LINKS.map((link) => (
                  <Link
                    key={link.href}
                    href={link.href}
                    onClick={() => setOpen(false)}
                    aria-current={isActive(link.href) ? 'page' : undefined}
                    className="flex min-h-10 items-center rounded-lg px-2 text-[13px] text-muted transition-colors hover:bg-surface-variant hover:text-heading focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
                  >
                    {link.label}
                  </Link>
                ))}
              </div>
            </nav>

            <div className="mt-auto border-t border-line-light px-5 py-5">
              <p className="font-display text-sm text-heading">Made in Ethiopia. Shared with the world.</p>
              <p className="mt-2 text-[11px] leading-relaxed text-muted">
                Free delivery in Addis Ababa over 5,000 ETB. Prices in Ethiopian Birr.
              </p>
            </div>
          </div>
        </div>
      )}
    </>
  );
}
