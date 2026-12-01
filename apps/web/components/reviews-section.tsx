import Link from 'next/link';
import { formatDate } from '@/lib/orders';
import { reviewBreakdown, type ReviewView } from '@/lib/data/reviews';
import { StarIcon } from '@/components/icons';
import { ReviewForm } from '@/components/review-form';

function Stars({ value, className = 'size-4' }: { value: number; className?: string }) {
  return (
    <span className="flex items-center gap-0.5" aria-label={`${value} out of 5 stars`}>
      {[1, 2, 3, 4, 5].map((step) => (
        <StarIcon
          key={step}
          className={`${className} ${step <= Math.round(value) ? 'text-gold' : 'text-line'}`}
        />
      ))}
    </span>
  );
}

export function ReviewsSection({
  reviews,
  productId,
  slug,
  viewerEmail,
  reviewed,
  error,
}: {
  reviews: ReviewView[];
  productId: string;
  slug: string;
  viewerEmail: string | null;
  reviewed?: boolean;
  error?: string;
}) {
  const { counts, total, average } = reviewBreakdown(reviews);

  return (
    <section id="reviews" className="border-t border-line-light bg-surface-variant/40 py-14 lg:py-16">
      <div className="container-page">
        <div className="flex flex-wrap items-end justify-between gap-4">
          <div>
            <p className="text-[12px] font-semibold uppercase tracking-[0.18em] text-accent">
              Reviews
            </p>
            <h2 className="mt-2 font-display text-[26px] leading-tight tracking-tight text-heading sm:text-[30px]">
              What buyers say
            </h2>
          </div>
          <Link href={`/product/${slug}#reviews`} className="text-sm font-medium text-muted">
            {total} {total === 1 ? 'review' : 'reviews'}
          </Link>
        </div>

        {reviewed && (
          <p role="status" className="mt-5 rounded-[var(--radius-sm)] bg-success-soft px-4 py-3 text-sm text-success">
            Thanks — your review is live and helps the next buyer.
          </p>
        )}
        {error && (
          <p role="alert" className="mt-5 rounded-[var(--radius-sm)] bg-danger-soft px-4 py-3 text-sm text-danger">
            {error}
          </p>
        )}

        <div className="mt-8 grid gap-8 lg:grid-cols-[320px_1fr] lg:gap-12">
          <aside className="space-y-5">
            <div className="rounded-[var(--radius)] border border-line bg-surface p-6">
              <div className="flex items-baseline gap-2">
                <span className="tnum font-display text-[44px] leading-none text-heading">
                  {total === 0 ? '—' : average.toFixed(1)}
                </span>
                <span className="text-sm text-muted">/ 5</span>
              </div>
              <Stars value={average} className="mt-2 size-4" />
              <p className="mt-1 text-xs text-muted">
                {total === 0 ? 'No reviews yet' : `${total} verified ${total === 1 ? 'review' : 'reviews'}`}
              </p>

              <ul className="mt-5 space-y-2">
                {[5, 4, 3, 2, 1].map((stars) => {
                  const count = counts[stars - 1];
                  const width = total === 0 ? 0 : Math.round((count / total) * 100);
                  return (
                    <li key={stars} className="flex items-center gap-2 text-xs text-muted">
                      <span className="w-3 text-right">{stars}</span>
                      <StarIcon className="size-3 text-gold" />
                      <span className="h-1.5 flex-1 overflow-hidden rounded-full bg-surface-variant">
                        <span className="block h-full rounded-full bg-gold" style={{ width: `${width}%` }} />
                      </span>
                      <span className="tnum w-6 text-right">{count}</span>
                    </li>
                  );
                })}
              </ul>
            </div>

            {viewerEmail ? (
              <ReviewForm productId={productId} slug={slug} />
            ) : (
              <div className="rounded-[var(--radius)] border border-dashed border-line bg-surface p-5 text-sm">
                <p className="text-ink">Bought this piece?</p>
                <p className="mt-1 text-xs text-muted">
                  Sign in to share how it fits and help other buyers.
                </p>
                <Link
                  href={`/login?next=${encodeURIComponent(`/product/${slug}#reviews`)}`}
                  className="mt-3 inline-flex h-10 items-center rounded-full bg-accent px-4 text-xs font-semibold text-on-accent hover:bg-accent-hover"
                >
                  Sign in to review
                </Link>
              </div>
            )}
          </aside>

          <div>
            {reviews.length === 0 ? (
              <div className="rounded-[var(--radius)] border border-dashed border-line p-10 text-center">
                <p className="text-sm text-muted">
                  No reviews yet. If you own this piece, be the first to write one.
                </p>
              </div>
            ) : (
              <ul className="space-y-4">
                {reviews.map((review) => (
                  <li key={review.id} className="rounded-[var(--radius)] border border-line bg-surface p-5">
                    <div className="flex flex-wrap items-center justify-between gap-2">
                      <div className="flex items-center gap-2">
                        <span className="grid size-8 place-items-center rounded-full bg-accent-soft text-xs font-semibold text-accent">
                          {review.user_name.charAt(0).toUpperCase()}
                        </span>
                        <div>
                          <p className="text-sm font-medium text-ink">{review.user_name}</p>
                          <p className="text-[11px] text-muted-2">
                            {formatDate(review.created_at)}
                            {review.is_verified_purchase ? ' · Verified purchase' : ''}
                          </p>
                        </div>
                      </div>
                      <Stars value={review.rating} className="size-3.5" />
                    </div>
                    <h3 className="mt-3 text-sm font-semibold text-heading">{review.title}</h3>
                    <p className="mt-1 whitespace-pre-line text-sm leading-relaxed text-muted">
                      {review.comment}
                    </p>
                    {review.seller_reply && (
                      <div className="mt-3 rounded-[var(--radius-sm)] bg-surface-variant p-3">
                        <p className="text-[11px] font-semibold uppercase tracking-wide text-accent">
                          Seller reply
                        </p>
                        <p className="mt-1 text-sm text-muted">{review.seller_reply}</p>
                      </div>
                    )}
                  </li>
                ))}
              </ul>
            )}
          </div>
        </div>
      </div>
    </section>
  );
}
