import { NextResponse } from 'next/server';
import { createClient } from '@/lib/supabase/server';

export const dynamic = 'force-dynamic';

const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export async function GET(request: Request) {
  const { searchParams } = new URL(request.url);
  const ids = [...new Set((searchParams.get('ids') ?? '')
    .split(',')
    .filter((id) => UUID_PATTERN.test(id)))].slice(0, 50);

  if (ids.length === 0) {
    return NextResponse.json({ listings: [] });
  }

  const supabase = await createClient();
  const { data, error } = await supabase
    .from('products')
    .select('id,status,listing_state,availability_status,count_in_stock')
    .in('id', ids);

  if (error) {
    return NextResponse.json({ error: 'Unable to verify saved listings.' }, { status: 503 });
  }

  // Public RLS intentionally omits paused, pending, rejected and deleted
  // listings for buyers. Missing IDs therefore resolve as unavailable.
  return NextResponse.json({
    listings: (data ?? []).map((row) => ({
      id: row.id,
      status: row.status,
      listingState: row.listing_state,
      availabilityStatus: row.availability_status,
      countInStock: row.count_in_stock,
    })),
  });
}
