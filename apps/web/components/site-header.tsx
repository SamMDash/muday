'use client';

import Image from 'next/image';
import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { CATEGORIES } from '@/lib/catalogue';
import { SearchIcon, UserIcon } from '@/components/icons';
import { CartLink } from '@/components/cart-link';
import { WishlistLink } from '@/components/wishlist-link';
import { SearchBar } from '@/components/search-bar';
import { MobileMenu } from '@/components/mobile-menu';

type Props = { userEmail?: string | null };

export function SiteHeader({ userEmail }: Props) {
  const pathname = usePathname();
  const isActive = (href: string) =>
    pathname === href || (href !== '/' && pathname.startsWith(`${href}/`));
  const isShopActive = pathname === '/products' || pathname.startsWith('/products/');

  return (
    <header className="site-header sticky top-0 z-40">
      <div className="site-header__tibeb" aria-hidden="true" />

      <div className="site-announcement">
        <div className="container-page flex h-8 items-center justify-between gap-4 text-[10px] sm:h-9 sm:text-[11px]">
          <p className="site-announcement__message">
            <span className="site-announcement__spark" aria-hidden="true">✳</span>
            Ethiopian style, thoughtfully brought together.
          </p>
          <nav aria-label="Customer service" className="hidden items-center gap-5 sm:flex">
            <Link href="/orders" className="site-utility-link">Track order</Link>
            <Link href="/seller" className="site-utility-link">Sell on MUDAY</Link>
            <Link href="/help" className="site-utility-link">Help</Link>
          </nav>
        </div>
      </div>

      <div className="container-page site-main-row flex min-h-[68px] items-center gap-3 py-2.5 md:min-h-[82px] md:gap-8 md:py-3">
        <Link href="/" aria-label="MUDAY home" className="site-wordmark group flex shrink-0 items-center">
          <Image
            src="/brand/muday-wordmark-gold.svg"
            alt="MUDAY"
            width={200}
            height={32}
            priority
            unoptimized
            className="site-wordmark__image h-7 w-auto md:h-9"
          />
        </Link>

        <div className="site-search-slot hidden min-w-0 flex-1 md:block">
          <SearchBar />
        </div>

        <nav className="ml-auto flex shrink-0 items-center gap-0.5 sm:gap-1" aria-label="Account and shopping">
          <Link
            href="/search"
            className="site-icon-action grid size-10 place-items-center rounded-full md:hidden"
            aria-label="Search products"
          >
            <SearchIcon />
          </Link>
          <Link
            href={userEmail ? '/account' : '/login'}
            className="site-account-action flex h-10 items-center gap-2 rounded-full px-2.5 text-sm font-medium sm:px-3"
            aria-label={userEmail ? 'Your account' : 'Sign in'}
          >
            <UserIcon />
            <span className="hidden lg:inline">{userEmail ? 'Account' : 'Sign in'}</span>
          </Link>
          <WishlistLink />
          <CartLink />
          <MobileMenu signedIn={Boolean(userEmail)} />
        </nav>
      </div>

      <div className="site-category-row">
        <div className="container-page flex items-center justify-between gap-5">
          <nav
            aria-label="Shop categories"
            className="site-category-nav flex min-w-0 flex-1 gap-1 overflow-x-auto [scrollbar-width:none] [&::-webkit-scrollbar]:hidden"
          >
            <Link
              href="/products"
              aria-current={isShopActive && pathname === '/products' ? 'page' : undefined}
              className={`site-category-link ${isShopActive && pathname === '/products' ? 'is-active' : ''}`}
            >
              Shop all
            </Link>
            {CATEGORIES.map((category) => {
              const href = '/products/' + category.slug;
              const active = isActive(href);
              return (
                <Link
                  key={category.slug}
                  href={href}
                  aria-label={'Shop ' + category.label}
                  aria-current={active ? 'page' : undefined}
                  className={`site-category-link ${active ? 'is-active' : ''}`}
                >
                  {category.label}
                </Link>
              );
            })}
          </nav>

          <nav aria-label="Discover MUDAY" className="site-discover-nav hidden shrink-0 items-center gap-1 lg:flex">
            <Link
              href="/shop-the-latest"
              aria-current={isActive('/shop-the-latest') ? 'page' : undefined}
              className={`site-category-link site-category-link--editorial ${isActive('/shop-the-latest') ? 'is-active' : ''}`}
            >
              New arrivals
            </Link>
            <Link
              href="/sellers"
              aria-current={isActive('/sellers') ? 'page' : undefined}
              className={`site-category-link site-category-link--editorial ${isActive('/sellers') ? 'is-active' : ''}`}
            >
              Our makers
            </Link>
          </nav>
        </div>
      </div>
    </header>
  );
}
