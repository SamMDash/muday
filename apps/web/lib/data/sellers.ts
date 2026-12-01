import { createClient } from '@/lib/supabase/server';
import type { ProductCard } from '@/lib/data/products';

export type SellerPreview = {
  id: string;
  shop_name: string;
  logo_url: string | null;
  rating: number | null;
  total_sales: number | null;
  is_verified: boolean | null;
  specialties: string[] | null;
  business_description: string | null;
  established_year: number | null;
  followers_count: number | null;
};

const SELLER_FIELDS =
  'id,shop_name,logo_url,rating,total_sales,is_verified,specialties,business_description,established_year,followers_count';

export async function getSellers(limit = 24): Promise<SellerPreview[]> {
  const supabase = await createClient();
  const { data, error } = await supabase
    .from('seller_profiles')
    .select(SELLER_FIELDS)
    .eq('approval_status', 'approved')
    .order('rating', { ascending: false })
    .limit(limit);

  if (error) {
    console.error('getSellers failed:', error.message);
    return [];
  }
  return (data ?? []) as SellerPreview[];
}

export async function getSeller(id: string): Promise<SellerPreview | null> {
  const supabase = await createClient();
  const { data, error } = await supabase
    .from('seller_profiles')
    .select(SELLER_FIELDS)
    .eq('id', id)
    .eq('approval_status', 'approved')
    .maybeSingle();

  if (error) {
    console.error('getSeller failed:', error.message);
    return null;
  }
  return (data as SellerPreview | null) ?? null;
}

export async function getSellerProducts(sellerId: string): Promise<ProductCard[]> {
  const supabase = await createClient();
  const { data, error } = await supabase
    .from('products')
    .select(
      'id,name,slug,price,currency,category,brand,images,thumbnail_url,rating,num_reviews,count_in_stock,is_new_arrival,is_on_sale,discount,created_at',
    )
    .eq('status', 'approved')
    .eq('seller_id', sellerId)
    .order('created_at', { ascending: false })
    .limit(48);

  if (error) {
    console.error('getSellerProducts failed:', error.message);
    return [];
  }
  return (data ?? []) as ProductCard[];
}
