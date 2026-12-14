import type { Metadata } from 'next';
import Link from 'next/link';
import { notFound } from 'next/navigation';
import { getProduct } from '@/lib/data/products';
import { getProductReviews } from '@/lib/data/reviews';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { ReviewsSection } from '@/components/reviews-section';

type Params = Promise<{ id: string }>;

export async function generateMetadata({ params }: { params: Params }): Promise<Metadata> {
  const { id } = await params;
  const product = await getProduct(id);
  return { title: product ? 'Reviews · ' + product.name : 'Reviews' };
}

export default async function ProductReviewsPage({ params }: { params: Params }) {
  const { id } = await params;
  const product = await getProduct(id);
  if (!product) notFound();
  const [reviews, supabase] = await Promise.all([getProductReviews(product.id), createClient()]);
  const { data: { user } } = await supabase.auth.getUser();

  return (
    <>
      <SiteHeader userEmail={user?.email} />
      <main id="main" className="min-h-[60vh] bg-bg py-8 sm:py-10">
        <div className="container-page max-w-5xl">
          <Link href={'/product/' + (product.slug ?? product.id)} className="mb-5 inline-flex items-center gap-2 text-xs font-medium text-muted transition-colors hover:text-accent">
            <span aria-hidden>←</span> Back to product
          </Link>
          <div className="mb-5 border-b border-line-light pb-4">
            <p className="text-[10px] font-semibold uppercase tracking-[0.16em] text-accent">MUDAY community</p>
            <h1 className="mt-1 font-display text-2xl tracking-tight text-heading">Reviews for {product.name}</h1>
            <p className="mt-1 text-xs text-muted">Ratings and experiences shared by customers.</p>
          </div>
          <ReviewsSection reviews={reviews} productId={product.id}
            slug={product.slug ?? product.id} viewerEmail={user?.email ?? null} />
        </div>
      </main>
      <SiteFooter />
    </>
  );
}
