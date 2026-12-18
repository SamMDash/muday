import { createClient } from '@/lib/supabase/server';

type ServerSupabaseClient = Awaited<ReturnType<typeof createClient>>;

/**
 * Checks the server-authoritative buyer membership entitlement.
 * Sellers and administrators are not subject to the buyer registration fee.
 * Errors fail closed for buyer-only features.
 */
export async function canAccessFullBuyerExperience(
  supabase: ServerSupabaseClient,
  userId: string,
): Promise<boolean> {
  const { data: profile, error: profileError } = await supabase
    .from('profiles')
    .select('role')
    .eq('id', userId)
    .maybeSingle();

  if (profileError) return false;

  const role = String(profile?.role ?? 'buyer').toLowerCase();
  if (role !== 'buyer') return true;

  const { data: hasMembership, error: membershipError } = await supabase.rpc(
    'has_active_membership',
    { p_user_id: userId },
  );

  return !membershipError && hasMembership === true;
}
