'use client';

import { useState } from 'react';
import { submitReview } from '@/app/product/[id]/review-actions';
import { StarIcon } from '@/components/icons';

export function ReviewForm({
  productId,
  slug,
}: {
  productId: string;
  slug: string;
}) {
  const [rating, setRating] = useState(5);
  const [hover, setHover] = useState<number | null>(null);
  const shown = hover ?? rating;

  return (
    <form
      action={submitReview}
      className="rounded-[var(--radius)] border border-line bg-surface p-5"
    >
      <input type="hidden" name="productId" value={productId} />
      <input type="hidden" name="slug" value={slug} />
      <input type="hidden" name="rating" value={rating} />

      <h3 className="text-[13px] font-semibold uppercase tracking-[0.14em] text-heading">
        Write a review
      </h3>

      <div className="mt-3 flex items-center gap-1" role="radiogroup" aria-label="Rating">
        {[1, 2, 3, 4, 5].map((value) => (
          <button
            key={value}
            type="button"
            role="radio"
            aria-checked={rating === value}
            aria-label={`${value} star${value === 1 ? '' : 's'}`}
            onClick={() => setRating(value)}
            onMouseEnter={() => setHover(value)}
            onMouseLeave={() => setHover(null)}
            className={`grid size-9 place-items-center rounded-full transition-colors ${
              value <= shown ? 'text-gold' : 'text-line'
            } hover:bg-surface-variant`}
          >
            <StarIcon className="size-5" />
          </button>
        ))}
        <span className="ml-2 text-sm text-muted">{shown} of 5</span>
      </div>

      <div className="mt-4 space-y-3">
        <input
          name="title"
          required
          minLength={3}
          placeholder="Sum it up — “Beautiful fit, true to size”"
          className="h-11 w-full rounded-[var(--radius-sm)] border border-line bg-bg px-3.5 text-sm text-ink placeholder:text-muted-2 focus:border-accent focus:outline-none"
        />
        <textarea
          name="comment"
          required
          minLength={10}
          rows={4}
          placeholder="How does it fit? How did it arrive? Help the next buyer."
          className="w-full rounded-[var(--radius-sm)] border border-line bg-bg px-3.5 py-3 text-sm text-ink placeholder:text-muted-2 focus:border-accent focus:outline-none"
        />
      </div>

      <button
        type="submit"
        className="mt-4 h-11 w-full rounded-full bg-accent text-sm font-semibold text-on-accent hover:bg-accent-hover"
      >
        Post review
      </button>
      <p className="mt-2 text-xs text-muted-2">
        You can edit your review any time by posting again.
      </p>
    </form>
  );
}
