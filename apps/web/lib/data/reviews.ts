import { createClient } from '@/lib/supabase/server';

export type ReviewView = {
  id: string;
  user_name: string;
  rating: number;
  title: string;
  comment: string;
  created_at: string;
  seller_reply: string | null;
};

export async function getProductReviews(productId: string): Promise<ReviewView[]> {
  const supabase = await createClient();
  const { data, error } = await supabase
    .from('reviews')
    .select('id,user_name,rating,title,comment,created_at,seller_reply')
    .eq('product_id', productId)
    .order('created_at', { ascending: false })
    .limit(20);

  if (error) {
    console.error('getProductReviews failed:', error.message);
    return [];
  }
  return (data ?? []) as ReviewView[];
}

export function reviewBreakdown(reviews: ReviewView[]) {
  const counts = [0, 0, 0, 0, 0];
  reviews.forEach((review) => {
    const index = Math.min(4, Math.max(0, Math.round(review.rating) - 1));
    counts[index] += 1;
  });
  const total = reviews.length;
  const average = total === 0 ? 0 : reviews.reduce((sum, r) => sum + r.rating, 0) / total;
  return { counts, total, average };
}

