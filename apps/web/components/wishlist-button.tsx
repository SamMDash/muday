'use client';

import { useWishlist } from '@/components/wishlist-provider';
import { HeartIcon } from '@/components/icons';

type Props = {
  id: string;
  name: string;
  href: string;
  price: number;
  currency: string;
  image: string | null;
  variant?: 'overlay' | 'inline';
};

export function WishlistButton({
  id,
  name,
  href,
  price,
  currency,
  image,
  variant = 'overlay',
}: Props) {
  const { has, toggle, ready } = useWishlist();
  const saved = ready && has(id);

  return (
    <button
      type="button"
      aria-pressed={saved}
      aria-label={saved ? `Remove ${name} from wishlist` : `Save ${name} to wishlist`}
      onClick={(event) => {
        event.preventDefault();
        toggle({ id, name, href, price, currency, image });
      }}
      className={
        variant === 'overlay'
          ? `grid size-9 place-items-center rounded-full border border-line-light bg-bg/90 shadow-sm backdrop-blur transition-colors hover:bg-surface ${
              saved ? 'text-accent' : 'text-ink'
            }`
          : `inline-flex h-11 items-center gap-2 rounded-full border border-line px-5 text-sm font-semibold transition-colors hover:border-ink ${
              saved ? 'text-accent' : 'text-ink'
            }`
      }
    >
      <HeartIcon className="size-[18px]" filled={saved} />
      {variant === 'inline' && <span>{saved ? 'Saved' : 'Save'}</span>}
    </button>
  );
}
