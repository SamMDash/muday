import Link from 'next/link';
import { CATEGORIES } from '@/lib/catalogue';

export function SiteFooter() {
  return (
    <footer className="mt-24 border-t border-line bg-surface">
      <div className="container-page grid gap-10 py-14 sm:grid-cols-2 lg:grid-cols-4">
        <div className="sm:col-span-2 lg:col-span-1">
          <p className="font-display text-2xl tracking-tight text-heading">MUDAY</p>
          <p className="mt-3 max-w-xs text-sm leading-relaxed text-muted">
            Hand-picked habesha wear, chiffon, leather and jewellery from
            verified Ethiopian makers, delivered to your door.
          </p>
          <p className="mt-6 text-xs text-muted-2">
            Bole Road, Addis Ababa
            <br />
            support@muday.et
          </p>
        </div>

        <nav aria-labelledby="footer-shop">
          <h2 id="footer-shop" className="text-[11px] font-semibold uppercase tracking-[0.16em] text-heading">
            Shop
          </h2>
          <ul className="mt-4 space-y-2.5 text-sm text-muted">
            {CATEGORIES.map((c) => (
              <li key={c.slug}>
                <Link
                  href={`/products/${c.slug}`}
                  aria-label={`Shop ${c.label}`}
                  className="transition-colors hover:text-accent"
                >
                  {c.label}
                </Link>
              </li>
            ))}
          </ul>
        </nav>

        <nav aria-labelledby="footer-help">
          <h2 id="footer-help" className="text-[11px] font-semibold uppercase tracking-[0.16em] text-heading">
            Help
          </h2>
          <ul className="mt-4 space-y-2.5 text-sm text-muted">
            <li><Link href="/orders" className="transition-colors hover:text-accent">Track an order</Link></li>
            <li><Link href="/help" className="transition-colors hover:text-accent">Delivery &amp; returns</Link></li>
            <li><Link href="/size-guide" className="transition-colors hover:text-accent">Size guide</Link></li>
            <li><Link href="/help#contact" className="transition-colors hover:text-accent">Contact us</Link></li>
            <li><Link href="/sellers" className="transition-colors hover:text-accent">Our makers</Link></li>
          </ul>
        </nav>

        <div>
          <h2 className="text-[11px] font-semibold uppercase tracking-[0.16em] text-heading">
            Save what you love
          </h2>
          <p className="mt-4 text-sm text-muted">
            An account keeps your bag, wishlist and order history across the website
            and the MUDAY app.
          </p>
          <div className="mt-4 flex flex-wrap gap-2">
            <Link
              href="/register"
              className="h-11 rounded-full bg-accent px-5 text-sm font-semibold leading-[44px] text-on-accent transition-colors hover:bg-accent-hover active:bg-accent-pressed"
            >
              Create account
            </Link>
            <Link
              href="/login"
              className="h-11 rounded-full border border-line px-5 text-sm font-semibold leading-[44px] text-ink transition-colors hover:border-ink"
            >
              Sign in
            </Link>
          </div>
        </div>
      </div>

      <div className="border-t border-line-light">
        <div className="container-page flex flex-col gap-2 py-6 text-xs text-muted-2 sm:flex-row sm:items-center sm:justify-between">
          <p>© {new Date().getFullYear()} MUDAY · Zemen Marketplace</p>
          <div className="flex flex-wrap gap-5">
            <Link href="/about" className="transition-colors hover:text-accent">About</Link>
            <Link href="/privacy" className="transition-colors hover:text-accent">Privacy</Link>
            <Link href="/terms" className="transition-colors hover:text-accent">Terms</Link>
            <span>Cash on delivery &amp; bank transfer</span>
          </div>
        </div>
      </div>
    </footer>
  );
}
