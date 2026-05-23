// @ts-ignore: Deno standard modules are not resolved locally
import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

// Fix Deno related IDE errors
// @ts-ignore: Deno is a global in the Edge Function environment
const DenoEnv = (globalThis as any).Deno;

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

// Helper: Create timestamp (Unix seconds)
function createTimeStamp(): string {
  return Math.floor(Date.now() / 1000).toString();
}

// Helper: Create random nonce string (32 chars)
function createNonceStr(): string {
  const chars = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz";
  let result = "";
  for (let i = 0; i < 32; i++) {
    result += chars.charAt(Math.floor(Math.random() * chars.length));
  }
  return result;
}

// Helper: Sign request with RSA SHA256
async function signRequest(requestData: Record<string, any>, privateKeyPem: string): Promise<string> {
  // Exclude fields from signing
  // NOTE: biz_content fields ARE included in the signature string, but the key "biz_content" itself is NOT.
  const excludeFields = ["sign", "sign_type", "header", "refund_info", "openType", "raw_request"];
  
  // Collect all fields to sign
  const fieldsToSign: Record<string, string> = {};
  
  for (const key in requestData) {
    if (excludeFields.includes(key)) continue;
    
    if (key === "biz_content" && typeof requestData[key] === "object") {
      // Flatten biz_content fields
      for (const bizKey in requestData[key]) {
        if (!excludeFields.includes(bizKey)) {
          fieldsToSign[bizKey] = String(requestData[key][bizKey]);
        }
      }
    } else {
      fieldsToSign[key] = String(requestData[key]);
    }
  }
  
  // Sort fields alphabetically and create signature string
  const sortedKeys = Object.keys(fieldsToSign).sort();
  const signString = sortedKeys
    .map(key => `${key}=${fieldsToSign[key]}`)
    .join("&");
  
  console.log("Sign string:", signString);
  
  // Import private key
  const privateKey = await crypto.subtle.importKey(
    "pkcs8",
    pemToArrayBuffer(privateKeyPem),
    {
      name: "RSA-PSS", // Use RSA-PSS for MGF1 padding
      hash: "SHA-256"
    },
    false,
    ["sign"]
  );
  
  // Sign the data
  const signatureBuffer = await crypto.subtle.sign(
    {
      name: "RSA-PSS",
      saltLength: 32, // Standard salt length for SHA-256
    },
    privateKey,
    new TextEncoder().encode(signString)
  );
  
  // Convert to Base64
  const signatureArray = Array.from(new Uint8Array(signatureBuffer));
  const signatureBase64 = btoa(String.fromCharCode(...signatureArray));
  
  return signatureBase64;
}

// Helper: Convert PEM to ArrayBuffer
function pemToArrayBuffer(pem: string): ArrayBuffer {
  // Remove PEM headers and newlines
  const pemContent = pem
    .replace(/-----BEGIN PRIVATE KEY-----/g, "")
    .replace(/-----BEGIN RSA PRIVATE KEY-----/g, "")
    .replace(/-----END PRIVATE KEY-----/g, "")
    .replace(/-----END RSA PRIVATE KEY-----/g, "")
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

// Step 1: Get Fabric Token
async function getFabricToken(baseUrl: string, fabricAppId: string, appSecret: string): Promise<string> {
  try {
    const response = await fetch(`${baseUrl}/payment/v1/token`, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "X-APP-Key": fabricAppId,
      },
      body: JSON.stringify({
        appSecret: appSecret
      })
    });
    
    if (!response.ok) {
      throw new Error(`Fabric token request failed: ${response.statusText}`);
    }
    
    const data = await response.json();
    console.log("Fabric token response:", data);
    
    if (!data.token) {
      throw new Error("No token in fabric token response");
    }
    
    return data.token;
  } catch (error) {
    console.error("Fabric token error:", error);
    throw error;
  }
}

// Step 2: Create pre-order request
async function createPreOrder(
  baseUrl: string,
  fabricAppId: string,
  fabricToken: string,
  requestObject: Record<string, any>,
  privateKey: string
): Promise<Record<string, any>> {
  try {
    // Sign the request
    const signature = await signRequest(requestObject, privateKey);
    requestObject.sign = signature;
    requestObject.sign_type = "SHA256WithRSA";
    
    console.log("Signed request object:", requestObject);
    
    const response = await fetch(`${baseUrl}/payment/v1/merchant/preOrder`, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "X-APP-Key": fabricAppId,
        "Authorization": fabricToken,
      },
      body: JSON.stringify(requestObject)
    });
    
    if (!response.ok) {
      throw new Error(`Pre-order creation failed: ${response.statusText}`);
    }
    
    const data = await response.json();
    console.log("Pre-order response:", data);
    return data;
  } catch (error) {
    console.error("Pre-order creation error:", error);
    throw error;
  }
}

serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const { orderId, amount, subject } = await req.json();
    
    if (!orderId || !amount) {
      throw new Error('Missing required parameters: orderId, amount');
    }

    // Get environment variables
    const TELEBIRR_BASE_URL = DenoEnv.env.get('TELEBIRR_BASE_URL') || 'https://196.188.120.3:38443/apiaccess/payment/gateway';
    const TELEBIRR_FABRIC_APP_ID = DenoEnv.env.get('TELEBIRR_FABRIC_APP_ID') || 'c4182ef8-9249-458a-985e-06d191f4d505';
    const TELEBIRR_APP_KEY = DenoEnv.env.get('TELEBIRR_APP_KEY') || 'fad0f06383c6297f545876694b974599';
    const TELEBIRR_APP_ID = DenoEnv.env.get('TELEBIRR_APP_ID') || '930231098009602';
    const TELEBIRR_SHORT_CODE = DenoEnv.env.get('TELEBIRR_SHORT_CODE') || '101011';
    const TELEBIRR_PRIVATE_KEY = DenoEnv.env.get('TELEBIRR_PRIVATE_KEY');
    const NOTIFY_URL = DenoEnv.env.get('TELEBIRR_NOTIFY_URL') || 'https://rqyudnsguyrelbgznaot.supabase.co/functions/v1/telebirr-webhook';

    if (!TELEBIRR_PRIVATE_KEY) {
      throw new Error('Missing TELEBIRR_PRIVATE_KEY environment variable');
    }

    // Step 1: Get Fabric Token
    console.log("Getting fabric token...");
    const fabricToken = await getFabricToken(TELEBIRR_BASE_URL, TELEBIRR_FABRIC_APP_ID, TELEBIRR_APP_KEY);
    
    // Step 2: Create pre-order request object
    const requestObject = {
      timestamp: createTimeStamp(),
      nonce_str: createNonceStr(),
      method: "payment.preorder",
      version: "1.0",
      biz_content: {
        notify_url: NOTIFY_URL,
        business_type: "BuyGoods",
        trade_type: "InApp",
        appid: TELEBIRR_APP_ID,
        merch_code: TELEBIRR_SHORT_CODE,
        merch_order_id: orderId, // Use the provided orderId instead of a random timestamp
        title: subject || 'Zemen Order Payment',
        total_amount: amount.toString(),
        trans_currency: "ETB",
        timeout_express: "120m",
        payee_identifier: TELEBIRR_SHORT_CODE,
        payee_identifier_type: "04",
        payee_type: "5000"
      }
    };
    
    console.log("Creating pre-order with request object:", requestObject);
    
    // Step 3: Create pre-order
    const preOrderResult = await createPreOrder(
      TELEBIRR_BASE_URL,
      TELEBIRR_FABRIC_APP_ID,
      fabricToken,
      requestObject,
      TELEBIRR_PRIVATE_KEY
    );
    
    // Extract prepay_id from response
    const prepayId = preOrderResult?.biz_content?.prepay_id;
    if (!prepayId) {
      throw new Error('No prepay_id in pre-order response');
    }

    // Step 4: Create the raw request for mobile SDK
    // This requires a second signature on a specific set of fields
    const mobileRequestPayload = {
      appid: TELEBIRR_APP_ID,
      merch_code: TELEBIRR_SHORT_CODE,
      nonce_str: createNonceStr(),
      prepay_id: prepayId,
      timestamp: createTimeStamp(),
    };
    
    const mobileSign = await signRequest(mobileRequestPayload, TELEBIRR_PRIVATE_KEY);

    return new Response(
      JSON.stringify({
        success: true,
        data: {
          ...mobileRequestPayload,
          sign: mobileSign,
          sign_type: "SHA256WithRSA",
          orderId: orderId,
        }
      }),
      { 
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        status: 200 
      }
    );
  } catch (error) {
    console.error("Error:", error);
    return new Response(
      JSON.stringify({ 
        success: false, 
        error: error instanceof Error ? error.message : String(error)
      }),
      { 
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        status: 400 
      }
    );
  }
});
