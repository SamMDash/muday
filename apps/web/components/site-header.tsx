import Link from 'next/link';
import { CATEGORIES } from '@/lib/catalogue';
import { SearchIcon, UserIcon } from '@/components/icons';
import { CartLink } from '@/components/cart-link';
import { WishlistLink } from '@/components/wishlist-link';

type Props = { userEmail?: string | null };

export function SiteHeader({ userEmail }: Props) {
  return (
    <header className="sticky top-0 z-40 border-b border-line-light bg-bg/85 backdrop-blur-md">
      <div className="border-b border-line-light bg-surface-variant/60">
        <div className="container-page flex h-9 items-center justify-between text-[11px] tracking-wide text-muted">
          <p>Free delivery in Addis Ababa on orders over 5,000 ETB</p>
          <div className="hidden items-center gap-5 sm:flex">
            <Link href="/orders" className="hover:text-accent">Track order</Link>
            <Link href="/seller" className="hover:text-accent">Sell on MUDAY</Link>
            <Link href="/help" className="hover:text-accent">Help</Link>
          </div>
        </div>
      </div>

      <div className="container-page flex h-16 items-center gap-4 md:h-20 md:gap-8">
        <Link href="/" className="flex shrink-0 items-baseline gap-1.5">
          <span className="font-display text-2xl leading-none tracking-tight text-heading md:text-[27px]">
            MUDAY
          </span>
          <span className="hidden text-[10px] font-medium uppercase tracking-[0.18em] text-accent sm:inline">
            Zemen
          </span>
        </Link>

        <form action="/search" className="relative hidden flex-1 md:block">
          <label htmlFor="site-search" className="sr-only">Search products</label>
          <SearchIcon className="pointer-events-none absolute left-4 top-1/2 size-4 -translate-y-1/2 text-muted-2" />
          <input
            id="site-search"
            name="q"
            type="search"
            placeholder="Search habesha dresses, chiffon, leather…"
            className="h-11 w-full rounded-full border border-line bg-surface pl-11 pr-4 text-sm text-ink placeholder:text-muted-2 transition-colors hover:border-muted-2/60 focus:border-accent focus:outline-none focus-visible:outline-none"
          />
        </form>

        <nav className="ml-auto flex items-center gap-1" aria-label="Account">
          <Link
            href="/search"
            className="grid size-11 place-items-center rounded-full text-ink transition-colors hover:bg-surface-variant md:hidden"
            aria-label="Search"
          >
            <SearchIcon />
          </Link>
          <Link
            href={userEmail ? '/account' : '/login'}
            className="flex h-11 items-center gap-2 rounded-full px-3 text-sm font-medium text-ink transition-colors hover:bg-surface-variant"
          >
            <UserIcon />
            <span className="hidden lg:inline">{userEmail ? 'Account' : 'Sign in'}</span>
          </Link>
          <WishlistLink />
          <CartLink />
        </nav>
      </div>

      <div className="border-t border-line-light">
        <div className="container-page">
          <nav aria-label="Categories" className="flex gap-1 overflow-x-auto [scrollbar-width:none] [&::-webkit-scrollbar]:hidden">
            <Link
              href="/products"
              className="whitespace-nowrap px-3 py-3 text-[12px] font-semibold uppercase tracking-[0.1em] text-ink transition-colors hover:text-accent"
            >
              All
            </Link>
            {CATEGORIES.map((category) => (
              <Link
                key={category.slug}
                href={`/products/${category.slug}`}
                aria-label={`Shop ${category.label}`}
                className="whitespace-nowrap px-3 py-3 text-[12px] font-semibold uppercase tracking-[0.1em] text-muted transition-colors hover:text-accent"
              >
                {category.label}
              </Link>
            ))}
          </nav>
        </div>
      </div>
    </header>
  );
}
