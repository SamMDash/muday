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
            <li><Link href="/help" className="transition-colors hover:text-accent">Size guide</Link></li>
            <li><Link href="/help" className="transition-colors hover:text-accent">Contact us</Link></li>
          </ul>
        </nav>

        <div>
          <h2 className="text-[11px] font-semibold uppercase tracking-[0.16em] text-heading">
            Get new drops first
          </h2>
          <p className="mt-4 text-sm text-muted">
            One email a week with what just landed from our makers.
          </p>
          <form className="mt-4 flex gap-2">
            <label htmlFor="newsletter" className="sr-only">Email address</label>
            <input
              id="newsletter"
              type="email"
              required
              placeholder="you@example.com"
              className="h-11 min-w-0 flex-1 rounded-full border border-line bg-bg px-4 text-sm text-ink placeholder:text-muted-2 focus:border-accent focus:outline-none"
            />
            <button
              type="submit"
              className="h-11 shrink-0 rounded-full bg-accent px-5 text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover active:bg-accent-pressed"
            >
              Join
            </button>
          </form>
        </div>
      </div>

      <div className="border-t border-line-light">
        <div className="container-page flex flex-col gap-2 py-6 text-xs text-muted-2 sm:flex-row sm:items-center sm:justify-between">
          <p>© {new Date().getFullYear()} MUDAY · Zemen Marketplace</p>
          <div className="flex gap-5">
            <Link href="/privacy" className="transition-colors hover:text-accent">Privacy</Link>
            <Link href="/terms" className="transition-colors hover:text-accent">Terms</Link>
            <span>Payments secured by Stripe</span>
          </div>
        </div>
      </div>
    </footer>
  );
}
