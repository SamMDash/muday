import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.39.7";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
};

const json = (body: Record<string, unknown>, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });

function cleanText(value: unknown, maxLength = 500): string {
  return typeof value === "string" ? value.trim().slice(0, maxLength) : "";
}

function cleanStringArray(value: unknown, maxItems: number, maxLength: number): string[] {
  if (!Array.isArray(value)) return [];
  return value
    .filter((item): item is string => typeof item === "string")
    .slice(0, maxItems)
    .map((item) => item.trim().slice(0, maxLength))
    .filter(Boolean);
}

function cleanObject(value: unknown): Record<string, unknown> {
  return value && typeof value === "object" && !Array.isArray(value)
    ? value as Record<string, unknown>
    : {};
}

serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "GET" && req.method !== "POST") {
    return json({ success: false, error: "Method not allowed" }, 405);
  }

  try {
    const authorization = req.headers.get("Authorization") ?? "";
    if (!authorization.toLowerCase().startsWith("bearer ")) {
      return json({ success: false, error: "Not authenticated" }, 401);
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
    if (!supabaseUrl || !serviceRoleKey) {
      return json({ success: false, error: "Profile service is not configured" }, 500);
    }

    // Use the caller's JWT for all database requests. The service-role key is
    // not used to bypass RLS or to authorize the user's profile access.
    const supabase = createClient(
      supabaseUrl,
      Deno.env.get("SUPABASE_ANON_KEY") ?? "",
      {
        global: { headers: { Authorization: authorization } },
        auth: { autoRefreshToken: false, persistSession: false },
      },
    );

    const { data: { user }, error: authError } = await supabase.auth.getUser();
    if (authError || !user) return json({ success: false, error: "Not authenticated" }, 401);

    const selectProfile = () => supabase
      .from("profiles")
      .select("*, seller_profile:seller_profiles(*), buyer_profile:buyer_profiles(*)")
      .eq("id", user.id)
      .maybeSingle();

    const { data: profile, error: profileError } = await selectProfile();
    if (profileError) throw profileError;
    if (profile) return json({ success: true, user: profile });

    // Recovery path for legacy identities whose signup trigger did not create
    // an application profile. Never accept admin or privileged roles from
    // user-editable Auth metadata; self-registration may only create buyers
    // or pending sellers.
    const metadata = cleanObject(user.user_metadata);
    const role = metadata.role === "seller" ? "seller" : "buyer";
    const name = cleanText(metadata.name || metadata.full_name, 120) ||
      user.email?.split("@")[0] || "User";

    const { error: insertError } = await supabase.from("profiles").insert({
      id: user.id,
      email: user.email,
      name,
      display_name: name,
      role,
    });
    if (insertError) {
      // A concurrent request may have created the profile after our first read.
      const { data: concurrentProfile, error: concurrentError } = await selectProfile();
      if (concurrentError || !concurrentProfile) throw insertError;
      return json({ success: true, user: concurrentProfile });
    }

    const { error: buyerProfileError } = await supabase.from("buyer_profiles").upsert({
      id: user.id,
      registration_fee_paid: false,
    }, { onConflict: "id", ignoreDuplicates: true });
    if (buyerProfileError) throw buyerProfileError;

    if (role === "seller") {
      const seller = cleanObject(metadata.seller_profile);
      const address = cleanObject(seller.businessAddress);
      const socialMedia = cleanObject(seller.socialMedia);
      const establishedYearValue = Number(seller.establishedYear);
      const establishedYear = Number.isInteger(establishedYearValue) &&
        establishedYearValue >= 1900 &&
        establishedYearValue <= new Date().getFullYear()
        ? establishedYearValue
        : new Date().getFullYear();

      const { error: sellerError } = await supabase.from("seller_profiles").insert({
        id: user.id,
        shop_name: cleanText(seller.shopName || seller.businessName, 160) || name,
        business_name: cleanText(seller.businessName || seller.shopName, 160) || name,
        business_category: cleanText(seller.businessCategory, 100),
        business_type: cleanText(seller.businessType, 80) || "Retail",
        business_description: cleanText(seller.businessDescription, 3000),
        business_address: address,
        established_year: establishedYear,
        specialties: cleanStringArray(seller.specialties, 30, 80),
        business_images: cleanStringArray(seller.businessImages, 6, 1000),
        logo_url: cleanText(seller.logoUrl, 1000) || null,
        website: cleanText(seller.website, 500),
        social_media: socialMedia,
        registration_type: "self-registered",
        approval_status: "pending",
        is_verified: false,
      });
      if (sellerError) throw sellerError;
    }

    const { data: finalProfile, error: finalError } = await selectProfile();
    if (finalError || !finalProfile) {
      throw finalError ?? new Error("The application profile could not be loaded after creation.");
    }

    return json({ success: true, user: finalProfile });
  } catch (error) {
    console.error("User profile synchronization failed", error);
    return json({
      success: false,
      error: error instanceof Error ? error.message : "Profile synchronization failed",
    }, 400);
  }
});
