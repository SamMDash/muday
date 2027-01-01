import { NextResponse } from 'next/server';
import { CATEGORIES } from '@/lib/catalogue';
import { createClient } from '@/lib/supabase/server';

export const dynamic = 'force-dynamic';

export type SuggestProduct = {
  id: string;
  name: string;
  slug: string | null;
  price: number;
  currency: string;
  image: string | null;
  craft: string | null;
};

export type SuggestPayload = {
  products: SuggestProduct[];
  crafts: Array<{ label: string; slug: string }>;
};

export async function GET(request: Request) {
  const { searchParams } = new URL(request.url);
  const term = (searchParams.get('q') ?? '')
    .slice(0, 80)
    .replace(/[^\p{L}\p{N}\s-]/gu, ' ')
    .replace(/\s+/g, ' ')
    .trim();

  if (term.length < 2) {
    return NextResponse.json({ products: [], crafts: [] } satisfies SuggestPayload);
  }

  const lower = term.toLowerCase();
  const crafts = CATEGORIES.filter(
    (category) =>
      category.label.toLowerCase().includes(lower) ||
      category.code.toLowerCase().includes(lower),
  )
    .slice(0, 3)
    .map((category) => ({ label: category.label, slug: category.slug }));

  const supabase = await createClient();
  const { data, error } = await supabase
    .from('products')
    .select('id,name,slug,price,currency,images,thumbnail_url,brand')
    .eq('status', 'approved')
    .eq('listing_state', 'active')
    .or(`name.ilike.%${term}%,brand.ilike.%${term}%,category.ilike.%${term}%`)
    .order('rating', { ascending: false, nullsFirst: false })
    .limit(6);

  if (error) {
    console.error('suggest failed:', error.message);
    return NextResponse.json({ products: [], crafts } satisfies SuggestPayload);
  }

  const products: SuggestProduct[] = (data ?? []).map((row) => ({
    id: row.id as string,
    name: row.name as string,
    slug: (row.slug as string | null) ?? null,
    price: Number(row.price ?? 0),
    currency: (row.currency as string | null) ?? 'ETB',
    image:
      ((row.images as string[] | null)?.find(Boolean) as string | undefined) ??
      ((row.thumbnail_url as string | null) ?? null),
    craft: (row.brand as string | null) ?? null,
  }));

  return NextResponse.json({ products, crafts } satisfies SuggestPayload);
}
