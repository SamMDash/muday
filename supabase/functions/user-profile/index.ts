import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.39.7";

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const supabase = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
      {
        global: {
          headers: {
            Authorization: req.headers.get('Authorization') ?? '',
          },
        },
      }
    );

    const { data: { user }, error: authError } = await supabase.auth.getUser();
    if (authError || !user) {
      return new Response(
        JSON.stringify({ success: false, error: 'Not authenticated' }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    const { data: profile, error: profileError } = await supabase
      .from('profiles')
      .select('*, seller_profile:seller_profiles(*), buyer_profile:buyer_profiles(*)')
      .eq('id', user.id)
      .maybeSingle();

    if (profileError) {
      throw profileError;
    }

    if (profile) {
      return new Response(
        JSON.stringify({ success: true, user: profile }),
        { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    const name =
      user.user_metadata?.name?.toString() ??
      user.user_metadata?.full_name?.toString() ??
      user.email?.split('@')[0] ??
      'User';

    const { data: upsertedProfile, error: upsertError } = await supabase
      .from('profiles')
      .upsert({
        id: user.id,
        email: user.email,
        name,
        display_name: name,
        role: 'buyer',
        created_at: new Date().toISOString(),
      })
      .select('*, seller_profile:seller_profiles(*), buyer_profile:buyer_profiles(*)')
      .maybeSingle();

    if (upsertError) {
      throw upsertError;
    }

    // Upsert buyer_profile (insert or update if exists)
    const { error: buyerError } = await supabase.from('buyer_profiles').upsert({
      id: user.id,
      registration_fee_paid: false,
    });

    if (buyerError) {
      // Log but don't fail if buyer profile upsert has issues
      console.error('Buyer profile upsert error:', buyerError);
    }

    // Refetch to get the fully populated profile with joins
    const { data: finalProfile, error: finalError } = await supabase
      .from('profiles')
      .select('*, seller_profile:seller_profiles(*), buyer_profile:buyer_profiles(*)')
      .eq('id', user.id)
      .single();

    if (finalError) {
      throw finalError;
    }

    return new Response(
      JSON.stringify({ success: true, user: finalProfile }),
      { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    );
  } catch (error) {
    return new Response(
      JSON.stringify({ success: false, error: error.message }),
      { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    );
  }
});
