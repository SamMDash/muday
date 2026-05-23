// @ts-ignore: Deno standard modules are not resolved locally
import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
// @ts-ignore: ESM modules are not resolved locally
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.39.7";

// Fix Deno related IDE errors
// @ts-ignore: Deno is a global in the Edge Function environment
const DenoEnv = (globalThis as any).Deno;

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

// Helper: Convert PEM to ArrayBuffer
function pemToArrayBuffer(pem: string): ArrayBuffer {
  // Remove PEM headers and newlines
  const pemContent = pem
    .replace(/-----BEGIN PUBLIC KEY-----/g, "")
    .replace(/-----BEGIN CERTIFICATE-----/g, "")
    .replace(/-----END PUBLIC KEY-----/g, "")
    .replace(/-----END CERTIFICATE-----/g, "")
    .replace(/\n/g, "")
    .trim();
  
  // Decode Base64
  const binaryString = atob(pemContent);
  const bytes = new Uint8Array(binaryString.length);
  for (let i = 0; i < binaryString.length; i++) {
    bytes[i] = binaryString.charCodeAt(i);
  }
  return bytes.buffer;
}

// Helper: Verify RSA SHA256 signature
async function verifySignature(payload: Record<string, any>, publicKeyPem: string): Promise<boolean> {
  try {
    // NOTE: biz_content fields ARE included in the signature string, but the key "biz_content" itself is NOT.
    const excludeFields = ["sign", "sign_type", "header", "refund_info", "openType", "raw_request"];
    
    // Get the signature from payload
    const signature = payload.sign;
    if (!signature) {
      console.log("No signature in payload");
      return false;
    }
    
    // Collect all fields to verify
    const fieldsToSign: Record<string, string> = {};
    
    for (const key in payload) {
      if (excludeFields.includes(key)) continue;
      
      if (key === "biz_content" && typeof payload[key] === "object") {
        // Flatten biz_content fields
        for (const bizKey in payload[key]) {
          if (!excludeFields.includes(bizKey)) {
            fieldsToSign[bizKey] = String(payload[key][bizKey]);
          }
        }
      } else {
        fieldsToSign[key] = String(payload[key]);
      }
    }
    
    // Sort fields and create verify string
    const sortedKeys = Object.keys(fieldsToSign).sort();
    const verifyString = sortedKeys
      .map(key => `${key}=${fieldsToSign[key]}`)
      .join("&");
    
    console.log("Verify string:", verifyString);
    console.log("Signature to verify:", signature);
    
    // Import public key
    const publicKey = await crypto.subtle.importKey(
      "spki",
      pemToArrayBuffer(publicKeyPem),
      {
        name: "RSA-PSS",
        hash: "SHA-256"
      },
      false,
      ["verify"]
    );
    
    // Decode signature from Base64
    const signatureBuffer = Uint8Array.from(atob(signature), c => c.charCodeAt(0));
    
    // Verify the signature
    const isValid = await crypto.subtle.verify(
      {
        name: "RSA-PSS",
        saltLength: 32,
      },
      publicKey,
      signatureBuffer,
      new TextEncoder().encode(verifyString)
    );
    
    return isValid;
  } catch (error) {
    console.error("Signature verification error:", error);
    return false;
  }
}

serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const payload = await req.json();
    console.log('Telebirr Webhook received:', payload);

    // Get public key from environment
    const TELEBIRR_PUBLIC_KEY = DenoEnv.env.get('TELEBIRR_PUBLIC_KEY');
    
    // 1. Verify Signature
    let isValid = false;
    if (TELEBIRR_PUBLIC_KEY) {
      isValid = await verifySignature(payload, TELEBIRR_PUBLIC_KEY);
      console.log("Signature valid:", isValid);
    } else {
      console.warn("TELEBIRR_PUBLIC_KEY not set, skipping signature verification");
      // For development, accept unsigned webhooks if key is not set
      isValid = true;
    }

    if (!isValid) {
      console.error("Webhook signature validation failed");
      return new Response(JSON.stringify({ code: 'fail', message: 'Invalid signature' }), { 
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        status: 400 
      });
    }

    // 2. Extract Data
    const outTradeNo = payload.outTradeNo || payload.merch_order_id || payload.order_id;
    const tradeNo = payload.tradeNo || payload.prepay_id || payload.transaction_id;
    const tradeStatus = payload.tradeStatus || payload.status || payload.trade_status;

    console.log("Processing payment:", { outTradeNo, tradeNo, tradeStatus });

    // 3. Update Database
    const supabase = createClient(
      DenoEnv.env.get('SUPABASE_URL') ?? '',
      DenoEnv.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
    );

    if (tradeStatus === 'Success' || tradeStatus === 'success' || tradeStatus === '00000000') {
      // Check if it's a registration fee or a product order
      if (outTradeNo && outTradeNo.startsWith('REG-')) {
        const userId = outTradeNo.replace('REG-', '');
        console.log("Updating registration fee for user:", userId);
        
        await supabase
          .from('buyer_profiles')
          .update({
            registration_fee_paid: true,
            registration_payment_method: 'telebirr',
            registration_transaction_id: tradeNo,
            registration_paid_at: new Date().toISOString(),
          })
          .eq('id', userId);
      } else if (outTradeNo) {
        console.log("Updating order:", outTradeNo);
        
        await supabase
          .from('orders')
          .update({
            is_paid: true,
            paid_at: new Date().toISOString(),
            payment_result: {
              transaction_id: tradeNo,
              method: 'telebirr',
              raw_payload: payload
            },
            status: 'processing'
          })
          .eq('id', outTradeNo);
      }
    }

    return new Response(JSON.stringify({ code: '0', message: 'success' }), { 
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      status: 200 
    });
  } catch (error) {
    console.error('Webhook error:', error);
    return new Response(JSON.stringify({ code: 'fail', message: error instanceof Error ? error.message : String(error) }), { 
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      status: 500 
    });
  }
});
