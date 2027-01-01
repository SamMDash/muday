import Link from 'next/link';
import { formatDate } from '@/lib/orders';
import { reviewBreakdown, type ReviewView } from '@/lib/data/reviews';
import { StarIcon } from '@/components/icons';
import { ReviewForm } from '@/components/review-form';

function Stars({ value, className = 'size-3.5' }: { value: number; className?: string }) {
  return (
    <span className="flex items-center gap-0.5" aria-label={value + ' out of 5 stars'}>
      {[1, 2, 3, 4, 5].map((step) => (
        <StarIcon key={step} className={className + ' ' + (step <= Math.round(value) ? 'text-gold' : 'text-line')} />
      ))}
    </span>
  );
}

export function ReviewsSection({
  reviews, productId, slug, viewerEmail, reviewed, error, compact = false,
}: {
  reviews: ReviewView[];
  productId: string;
  slug: string;
  viewerEmail: string | null;
  reviewed?: boolean;
  error?: string;
  compact?: boolean;
}) {
  const { counts, total, average } = reviewBreakdown(reviews);
  const visibleReviews = compact ? reviews.slice(0, 3) : reviews;

  return (
    <section id="reviews" className={compact ? 'border-t border-line-light bg-surface-variant/35 py-9 lg:py-11' : 'py-8'}>
      <div className={compact ? 'container-page' : 'w-full'}>
        <div className="flex flex-wrap items-end justify-between gap-3">
          <div>
            <p className="text-[10px] font-semibold uppercase tracking-[0.16em] text-accent">Customer feedback</p>
            <h2 className="mt-1.5 font-display text-[21px] leading-tight tracking-tight text-heading">
              {compact ? 'Reviews from buyers' : 'Customer reviews'}
            </h2>
            <p className="mt-1 text-xs text-muted">
              {total === 0 ? 'No customer reviews yet' : total + (total === 1 ? ' customer review' : ' customer reviews')}
            </p>
            <p className="mt-1 max-w-xl text-[11px] leading-relaxed text-muted-2">
              Reviews are shared by community members. MUDAY does not verify purchases or transactions.
            </p>
          </div>
          {compact && (
            <Link href={'/product/' + slug + '/reviews'} className="inline-flex h-8 items-center gap-1 rounded-full border border-line bg-surface px-3 text-xs font-semibold text-ink transition-colors hover:border-accent hover:text-accent">
              See all reviews <span aria-hidden>→</span>
            </Link>
          )}
        </div>

        {reviewed && <p role="status" className="mt-4 rounded-lg bg-success-soft px-3 py-2 text-xs text-success">Thanks — your review is live and helps the next buyer.</p>}
        {error && <p role="alert" className="mt-4 rounded-lg bg-danger-soft px-3 py-2 text-xs text-danger">{error}</p>}

        <div className={compact ? 'mt-5 grid gap-4 lg:grid-cols-[250px_minmax(0,1fr)]' : 'mt-5 grid gap-5 lg:grid-cols-[280px_minmax(0,1fr)]'}>
          <aside className="space-y-3">
            <div className="rounded-xl border border-line bg-surface p-4 shadow-[var(--shadow-1)]">
              <div className="flex items-center gap-3">
                <span className="tnum font-display text-[34px] leading-none tracking-tight text-heading">
                  {total === 0 ? '—' : average.toFixed(1)}
                </span>
                <div>
                  <Stars value={average} />
                  <p className="mt-1 text-[11px] text-muted">
                    {total === 0 ? 'Be the first to rate' : 'Based on ' + total + (total === 1 ? ' review' : ' reviews')}
                  </p>
                </div>
              </div>
              <ul className="mt-4 space-y-1.5">
                {[5, 4, 3, 2, 1].map((stars) => {
                  const count = counts[stars - 1];
                  const width = total === 0 ? 0 : Math.round((count / total) * 100);
                  return (
                    <li key={stars} className="flex items-center gap-2 text-[11px] text-muted">
                      <span className="w-2.5 text-right">{stars}</span>
                      <StarIcon className="size-3 text-gold" />
                      <span className="h-1.5 flex-1 overflow-hidden rounded-full bg-surface-variant">
                        <span className="block h-full rounded-full bg-gold" style={{ width: width + '%' }} />
                      </span>
                      <span className="tnum w-5 text-right">{count}</span>
                    </li>
                  );
                })}
              </ul>
            </div>

            {viewerEmail ? (
              <ReviewForm productId={productId} slug={slug} />
            ) : (
              <div className="rounded-xl border border-line bg-surface p-4">
                <p className="text-sm font-semibold text-heading">Have this piece?</p>
                <p className="mt-1 text-xs leading-relaxed text-muted">Sign in to share your experience and help other buyers decide.</p>
                <Link href={'/login?next=' + encodeURIComponent('/product/' + slug + '/reviews')} className="mt-3 inline-flex h-9 items-center rounded-full bg-accent px-3.5 text-xs font-semibold text-on-accent hover:bg-accent-hover">
                  Sign in to review
                </Link>
              </div>
            )}
          </aside>

          <div className="min-w-0">
            {visibleReviews.length === 0 ? (
              <div className="grid min-h-36 place-items-center rounded-xl border border-dashed border-line bg-surface px-5 py-8 text-center">
                <div>
                  <span className="mx-auto grid size-9 place-items-center rounded-full bg-accent-soft text-accent"><StarIcon className="size-4" /></span>
                  <p className="mt-2 text-sm font-medium text-heading">No reviews yet</p>
                  <p className="mt-1 text-xs text-muted">Be the first to share an honest experience with this product.</p>
                </div>
              </div>
            ) : (
              <ul className="space-y-3">
                {visibleReviews.map((review) => (
                  <li key={review.id} className="rounded-xl border border-line bg-surface p-4 shadow-[var(--shadow-1)]">
                    <div className="flex flex-wrap items-center justify-between gap-2">
                      <div className="flex min-w-0 items-center gap-2.5">
                        <span className="grid size-8 shrink-0 place-items-center rounded-full bg-accent-soft text-xs font-semibold text-accent">
                          {review.user_name.charAt(0).toUpperCase()}
                        </span>
                        <div className="min-w-0">
                          <p className="truncate text-[13px] font-semibold text-ink">{review.user_name}</p>
                          <p className="text-[10px] text-muted-2">{formatDate(review.created_at)}</p>
                        </div>
                      </div>
                      <Stars value={review.rating} className="size-3" />
                    </div>
                    <h3 className="mt-3 text-[13px] font-semibold text-heading">{review.title}</h3>
                    <p className="mt-1 whitespace-pre-line text-[13px] leading-[1.6] text-muted">{review.comment}</p>
                    {review.seller_reply && (
                      <div className="mt-3 rounded-lg bg-surface-variant/70 px-3 py-2.5">
                        <p className="text-[10px] font-semibold uppercase tracking-[0.1em] text-accent">Seller response</p>
                        <p className="mt-1 text-xs leading-relaxed text-muted">{review.seller_reply}</p>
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
