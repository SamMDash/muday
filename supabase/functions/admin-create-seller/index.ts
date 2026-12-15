import { createClient } from "npm:@supabase/supabase-js@2.49.1";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body: Record<string, unknown>, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function cleanText(value: unknown, maxLength = 500): string {
  return typeof value === "string" ? value.trim().slice(0, maxLength) : "";
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ success: false, error: "Method not allowed" }, 405);

  try {
    const authorization = req.headers.get("Authorization") ?? "";
    const token = authorization.replace(/^Bearer\\s+/i, "").trim();
    if (!token) return json({ success: false, error: "Authentication required" }, 401);

    const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
    if (!supabaseUrl || !anonKey || !serviceRoleKey) {
      console.error("admin-create-seller is missing Supabase environment configuration");
      return json({ success: false, error: "Seller creation is not configured" }, 500);
    }

    const userClient = createClient(supabaseUrl, anonKey, {
      auth: { autoRefreshToken: false, persistSession: false },
      global: { headers: { Authorization: authorization } },
    });
    const adminClient = createClient(supabaseUrl, serviceRoleKey, {
      auth: { autoRefreshToken: false, persistSession: false },
    });

    const { data: authData, error: authError } = await userClient.auth.getUser(token);
    const requester = authData.user;
    if (authError || !requester) {
      return json({ success: false, error: "Your session is invalid or has expired. Sign in again." }, 401);
    }

    // Authorize against the protected database profile, never editable user_metadata.
    const { data: requesterProfile, error: requesterProfileError } = await adminClient
      .from("profiles")
      .select("role")
      .eq("id", requester.id)
      .maybeSingle();
    if (requesterProfileError || requesterProfile?.role?.toString().toLowerCase() !== "admin") {
      return json({ success: false, error: "Administrator permission is required." }, 403);
    }

    const body = await req.json().catch(() => null);
    if (!body || typeof body !== "object") {
      return json({ success: false, error: "Invalid request body." }, 400);
    }

    const name = cleanText(body.name, 120);
    const email = cleanText(body.email, 254).toLowerCase();
    const phoneNumber = cleanText(body.phoneNumber, 40);
    const sellerProfile = body.sellerProfile;
    if (name.length < 2) return json({ success: false, error: "Enter the seller full name." }, 400);
    if (!/^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$/.test(email)) {
      return json({ success: false, error: "Enter a valid email address." }, 400);
    }
    if (!sellerProfile || typeof sellerProfile !== "object" || Array.isArray(sellerProfile)) {
      return json({ success: false, error: "Business profile details are required." }, 400);
    }

    const businessName = cleanText(sellerProfile.businessName, 160);
    const businessCategory = cleanText(sellerProfile.businessCategory, 100);
    const businessDescription = cleanText(sellerProfile.businessDescription, 3000);
    const businessAddress = sellerProfile.businessAddress &&
      typeof sellerProfile.businessAddress === "object" && !Array.isArray(sellerProfile.businessAddress)
      ? sellerProfile.businessAddress
      : {};
    const city = cleanText(businessAddress.city, 100);
    if (!businessName || !businessCategory || !city) {
      return json({ success: false, error: "Business name, category, and city are required." }, 400);
    }

    const specialties = Array.isArray(sellerProfile.specialties)
      ? sellerProfile.specialties
          .filter((value: unknown) => typeof value === "string")
          .slice(0, 30)
          .map((value: string) => value.trim().slice(0, 80))
          .filter(Boolean)
      : [];
    const businessImages = Array.isArray(sellerProfile.businessImages)
      ? sellerProfile.businessImages
          .filter((value: unknown) => typeof value === "string")
          .slice(0, 6)
          .map((value: string) => value.trim())
          .filter(Boolean)
      : [];
    const socialMedia = sellerProfile.socialMedia &&
      typeof sellerProfile.socialMedia === "object" && !Array.isArray(sellerProfile.socialMedia)
      ? sellerProfile.socialMedia
      : {};

    // Ignore client-supplied role/approval/verification flags. The trigger
    // creates the seller as pending, then this trusted function approves it.
    const metadata = {
      name,
      role: "seller",
      phoneNumber,
      seller_profile: {
        shopName: businessName,
        businessName,
        businessCategory,
        businessType: cleanText(sellerProfile.businessType, 80) || "Retail",
        businessDescription,
        businessAddress,
        establishedYear: Number.isInteger(sellerProfile.establishedYear)
          ? sellerProfile.establishedYear
          : new Date().getFullYear(),
        specialties,
        businessImages,
        website: cleanText(sellerProfile.website, 500),
        socialMedia,
      },
    };

    const { data: inviteData, error: inviteError } =
      await adminClient.auth.admin.inviteUserByEmail(email, {
        data: metadata,
        redirectTo: "zemen://auth",
      });
    if (inviteError || !inviteData.user) {
      const message = inviteError?.message ?? "Could not create the seller invitation.";
      const duplicate = /already|registered|exists/i.test(message);
      return json({
        success: false,
        error: duplicate ? "An account with this email address already exists." : message,
      }, duplicate ? 409 : 400);
    }

    const sellerId = inviteData.user.id;
    try {
      const { data: profile, error: profileError } = await adminClient
        .from("profiles")
        .update({ role: "seller", phone_number: phoneNumber || null })
        .eq("id", sellerId)
        .select("id")
        .maybeSingle();
      if (profileError || !profile) {
        throw profileError ?? new Error("The seller account profile was not created.");
      }

      const { data: seller, error: sellerError } = await adminClient
        .from("seller_profiles")
        .update({
          registration_type: "admin-created",
          approval_status: "approved",
          is_verified: true,
        })
        .eq("id", sellerId)
        .select("id")
        .maybeSingle();
      if (sellerError || !seller) {
        throw sellerError ?? new Error("The seller business profile was not created.");
      }
    } catch (provisionError) {
      // Roll back the Auth identity if its application profiles were not provisioned.
      const { error: rollbackError } = await adminClient.auth.admin.deleteUser(sellerId);
      if (rollbackError) console.error("Could not roll back incomplete seller invite", rollbackError);
      throw provisionError;
    }

    return json({
      success: true,
      userId: sellerId,
      email,
      invitationSent: true,
      approvalStatus: "approved",
    });
  } catch (error) {
    console.error("Administrator seller creation failed", error);
    return json({
      success: false,
      error: error instanceof Error ? error.message : "Seller creation failed.",
    }, 500);
  }
});