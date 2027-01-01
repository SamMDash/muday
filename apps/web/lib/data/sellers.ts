import { createClient } from '@/lib/supabase/server';
import type { ProductCard } from '@/lib/data/products';

export type SellerPreview = {
  id: string;
  shop_name: string;
  business_category: string | null;
  name: string;
  photo_url: string | null;
  logo_url: string | null;
  rating: number | null;
  total_sales: number | null;
  is_verified: boolean | null;
  specialties: string[] | null;
  business_description: string | null;
  established_year: number | null;
  followers_count: number | null;
  business_address: Record<string, unknown> | null;
};

const SELLER_FIELDS =
  'id,shop_name,business_category,logo_url,rating,total_sales,is_verified,specialties,business_description,established_year,followers_count,business_address';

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
  const shops = data ?? [];
  if (shops.length === 0) return [];

  const { data: profiles } = await supabase
    .from('public_profiles')
    .select('id,name,display_name,photo_url')
    .in('id', shops.map((shop) => shop.id))
    .eq('role', 'seller');
  const byId = new Map((profiles ?? []).map((profile) => [profile.id, profile]));

  return shops.map((shop) => {
    const profile = byId.get(shop.id);
    return {
      ...(shop as Omit<SellerPreview, 'name' | 'photo_url'>),
      name: profile?.display_name?.trim() || profile?.name?.trim() || shop.shop_name,
      photo_url: profile?.photo_url || shop.logo_url || null,
    } as SellerPreview;
  });
}

export async function getSeller(id: string): Promise<SellerPreview | null> {
  const supabase = await createClient();
  const [sellerResult, profileResult] = await Promise.all([
    supabase.from('seller_profiles').select(SELLER_FIELDS)
      .eq('id', id).eq('approval_status', 'approved').maybeSingle(),
    supabase.from('public_profiles').select('id,name,display_name,photo_url')
      .eq('id', id).eq('role', 'seller').maybeSingle(),
  ]);

  if (sellerResult.error) {
    console.error('getSeller failed:', sellerResult.error.message);
    return null;
  }
  if (!sellerResult.data) return null;

  const shop = sellerResult.data;
  const profile = profileResult.data;
  return {
    ...(shop as Omit<SellerPreview, 'name' | 'photo_url'>),
    name: profile?.display_name?.trim() || profile?.name?.trim() || shop.shop_name,
    photo_url: profile?.photo_url || shop.logo_url || null,
  } as SellerPreview;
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
