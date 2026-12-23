'use server';

import { revalidatePath } from 'next/cache';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { hasPurchased } from '@/lib/data/reviews';

export async function submitReview(formData: FormData) {
  const productId = String(formData.get('productId') ?? '').trim();
  const requestedSlug = String(formData.get('slug') ?? '').trim();
  const slug = /^[a-z0-9-]{1,180}$/i.test(requestedSlug) ? requestedSlug : productId;
  const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

  const rating = Number(formData.get('rating'));
  const title = String(formData.get('title') ?? '').trim();
  const comment = String(formData.get('comment') ?? '').trim();

  const back = (message: string) =>
    redirect(`/product/${slug}?reviewError=${encodeURIComponent(message)}#reviews`);

  if (!uuid.test(productId)) return back('That product could not be found.');
  if (!Number.isInteger(rating) || rating < 1 || rating > 5) {
    return back('Choose a rating from 1 to 5 stars.');
  }
  if (title.length < 3 || comment.length < 10) {
    return back('Add a short title and at least a sentence of feedback.');
  }

  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) {
    redirect(`/login?next=${encodeURIComponent(`/product/${slug}#reviews`)}`);
  }

  const { data: profile } = await supabase
    .from('profiles')
    .select('name')
    .eq('id', user.id)
    .maybeSingle();

  const verified = await hasPurchased(productId, user.id);

  const { error } = await supabase.from('reviews').upsert(
    {
      product_id: productId,
      user_id: user.id,
      user_name: profile?.name || user.email?.split('@')[0] || 'MUDAY customer',
      rating,
      title,
      comment,
      is_verified_purchase: verified,
    },
    { onConflict: 'product_id,user_id' },
  );

  if (error) {
    console.error('product review submission failed:', error.code ?? 'unknown_database_error');
    return back('Your review could not be submitted. Please check the details and try again.');
  }

  revalidatePath(`/product/${slug}`);
  redirect(`/product/${slug}?reviewed=1#reviews`);
}
