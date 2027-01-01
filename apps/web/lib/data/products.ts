import { createClient } from '@/lib/supabase/server';
import { money } from '@/lib/catalogue';

export type ProductCard = {
  id: string;
  name: string;
  slug: string | null;
  price: number;
  currency: string;
  category: string | null;
  brand: string | null;
  main_category: string | null;
  subcategory: string | null;
  product_brand: string | null;
  pricing_strategy: string | null;
  images: string[] | null;
  thumbnail_url: string | null;
  rating: number | null;
  num_reviews: number | null;
  count_in_stock: number | null;
  availability_status: string | null;
  is_new_arrival: boolean | null;
  is_on_sale: boolean | null;
  discount: number | null;
  created_at: string | null;
};

const CARD_FIELDS =
  'id,name,slug,price,currency,category,brand,main_category,subcategory,product_brand,pricing_strategy,images,thumbnail_url,rating,num_reviews,count_in_stock,availability_status,is_new_arrival,is_on_sale,discount,created_at';

export async function getFeaturedProducts(limit = 8): Promise<ProductCard[]> {
  const supabase = await createClient();
  const { data, error } = await supabase
    .from('products')
    .select(CARD_FIELDS)
    .eq('status', 'approved')
    .eq('listing_state', 'active')
    .order('created_at', { ascending: false })
    .limit(limit);

  if (error) {
    console.error('getFeaturedProducts failed:', error.message);
    return [];
  }
  return disambiguate((data ?? []) as ProductCard[]);
}

export async function getCategoryCounts(): Promise<Record<string, number>> {
  const supabase = await createClient();
  const { data, error } = await supabase
    .from('products')
    .select('main_category')
    .eq('status', 'approved')
    .eq('listing_state', 'active')
    .limit(1000);

  if (error) {
    console.error('getCategoryCounts failed:', error.message);
    return {};
  }

  return (data ?? []).reduce<Record<string, number>>((acc, row) => {
    const key = (row.main_category as string | null) ?? 'OTHERS';
    acc[key] = (acc[key] ?? 0) + 1;
    return acc;
  }, {});
}

export function productHref(product: Pick<ProductCard, 'id' | 'slug'>) {
  return `/product/${product.slug || product.id}`;
}

export function productImage(product: ProductCard) {
  const first = product.images?.find(Boolean);
  return first || product.thumbnail_url || null;
}

export type ProductDetail = ProductCard & {
  description: string | null;
  seller_id: string | null;
  material: string | null;
  style: string | null;
  sku: string | null;
  specifications: string[] | null;
  care_instructions: string[] | null;
  features: string[] | null;
  tags: string[] | null;
};

const DETAIL_FIELDS =
  'description,seller_id,material,style,sku,specifications,care_instructions,features,tags';

const PAGE_SIZE = 24;

export type ProductSort = 'newest' | 'price-asc' | 'price-desc' | 'rating';

export async function getProducts(options: {
  categoryCode?: string | null;
  query?: string | null;
  page?: number;
  sort?: ProductSort;
  inStock?: boolean;
  minPrice?: number | null;
  maxPrice?: number | null;
}): Promise<{ items: ProductCard[]; total: number }> {
  const supabase = await createClient();
  const page = Math.max(1, options.page ?? 1);
  const from = (page - 1) * PAGE_SIZE;

  let builder = supabase
    .from('products')
    .select(CARD_FIELDS, { count: 'exact' })
    .eq('status', 'approved')
    .eq('listing_state', 'active')
    .range(from, from + PAGE_SIZE - 1);

  switch (options.sort) {
    case 'price-asc':
      builder = builder.order('price', { ascending: true });
      break;
    case 'price-desc':
      builder = builder.order('price', { ascending: false });
      break;
    case 'rating':
      builder = builder.order('rating', { ascending: false, nullsFirst: false });
      break;
    default:
      builder = builder.order('created_at', { ascending: false });
  }

  if (options.categoryCode) builder = builder.eq('main_category', options.categoryCode);
  if (options.inStock) {
    builder = builder.or(
      'and(availability_status.eq.available,or(count_in_stock.is.null,count_in_stock.gt.0)),and(availability_status.eq.limited,count_in_stock.gt.0)',
    );
  }
  if (options.minPrice != null) builder = builder.gte('price', options.minPrice);
  if (options.maxPrice != null) builder = builder.lt('price', options.maxPrice);
  if (options.query) {
    const term = options.query.slice(0, 80).replace(/[^\p{L}\p{N}\s-]/gu, ' ').replace(/\s+/g, ' ').trim();
    if (term) builder = builder.or(`name.ilike.%${term}%,description.ilike.%${term}%`);
  }

  const { data, error, count } = await builder;
  if (error) {
    console.error('getProducts failed:', error.message);
    return { items: [], total: 0 };
  }
  return { items: disambiguate((data ?? []) as ProductCard[]), total: count ?? 0 };
}

/**
 * Two listings can share a name. Appending the price to the later one keeps
 * the page readable and every product link unambiguous.
 */
function disambiguate(items: ProductCard[]): ProductCard[] {
  const seen = new Map<string, number>();
  return items.map((item) => {
    const count = (seen.get(item.name) ?? 0) + 1;
    seen.set(item.name, count);
    return count === 1
      ? item
      : { ...item, name: `${item.name} (${money(item.price, item.currency)})` };
  });
}

export async function getProduct(idOrSlug: string): Promise<ProductDetail | null> {
  const supabase = await createClient();
  const isUuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(
    idOrSlug,
  );
  const { data, error } = await supabase
    .from('products')
    .select(`${CARD_FIELDS},${DETAIL_FIELDS}`)
    .eq(isUuid ? 'id' : 'slug', idOrSlug)
    .eq('status', 'approved')
    .eq('listing_state', 'active')
    .maybeSingle();

  if (error) {
    console.error('getProduct failed:', error.message);
    return null;
  }
  return (data as ProductDetail | null) ?? null;
}

export async function getRelatedProducts(
  product: Pick<ProductDetail, 'id' | 'main_category' | 'brand'>,
  limit = 4,
): Promise<ProductCard[]> {
  const supabase = await createClient();
  let builder = supabase
    .from('products')
    .select(CARD_FIELDS)
    .eq('status', 'approved')
    .eq('listing_state', 'active')
    .neq('id', product.id)
    .limit(limit);

  const mainCategory = product.main_category ?? product.brand;
  if (mainCategory) builder = builder.eq('main_category', mainCategory);

  const { data, error } = await builder;
  if (error) return [];
  return (data ?? []) as ProductCard[];
}

export const CATALOGUE_PAGE_SIZE = PAGE_SIZE;
