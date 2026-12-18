import Image from 'next/image';
import Link from 'next/link';
import { CATEGORIES } from '@/lib/catalogue';
import { SearchIcon, UserIcon } from '@/components/icons';
import { CartLink } from '@/components/cart-link';
import { WishlistLink } from '@/components/wishlist-link';
import { SearchBar } from '@/components/search-bar';
import { MobileMenu } from '@/components/mobile-menu';

type Props = { userEmail?: string | null };

export function SiteHeader({ userEmail }: Props) {
  return (
    <header className="site-header sticky top-0 z-40">
      <div className="site-header__tibeb" aria-hidden="true" />
      <div className="site-announcement">
        <div className="container-page flex h-9 items-center justify-between text-[11px] tracking-wide">
          <p>Ethiopian style, thoughtfully brought together.</p>
          <div className="hidden items-center gap-5 sm:flex">
            <Link href="/orders" className="site-utility-link">Track order</Link>
            <Link href="/seller" className="site-utility-link">Sell on MUDAY</Link>
            <Link href="/help" className="site-utility-link">Help</Link>
          </div>
        </div>
      </div>
      <div className="container-page site-main-row flex h-[68px] items-center gap-3 md:h-[78px] md:gap-7">
        <Link href="/" aria-label="MUDAY home" className="site-wordmark group flex shrink-0 items-center">
          <Image
            src="/brand/muday-wordmark-gold.svg"
            alt="MUDAY"
            width={200}
            height={32}
            priority
            unoptimized
            className="h-7 w-auto md:h-8"
          />
        </Link>
        <SearchBar />
        <nav className="ml-auto flex shrink-0 items-center gap-0.5" aria-label="Account">
          <Link href="/search" className="site-icon-action grid size-10 place-items-center rounded-full md:hidden" aria-label="Search">
            <SearchIcon />
          </Link>
          <Link href={userEmail ? '/account' : '/login'} className="site-account-action flex h-10 items-center gap-2 rounded-full px-2.5 text-sm font-medium">
            <UserIcon />
            <span className="hidden lg:inline">{userEmail ? 'Account' : 'Sign in'}</span>
          </Link>
          <WishlistLink />
          <CartLink />
          <MobileMenu signedIn={Boolean(userEmail)} />
        </nav>
      </div>
      <div className="site-category-row">
        <div className="container-page">
          <nav aria-label="Categories" className="flex gap-1 overflow-x-auto [scrollbar-width:none] [&::-webkit-scrollbar]:hidden">
            <Link href="/products" className="site-category-link">All</Link>
            {CATEGORIES.map((category) => (
              <Link
                key={category.slug}
                href={'/products/' + category.slug}
                aria-label={'Shop ' + category.label}
                className="site-category-link"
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
