import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
const page=(title:string,msg:string,status=200)=>new Response(`<!doctype html><meta name="viewport" content="width=device-width,initial-scale=1"><title>${title}</title><body style="font:16px Arial;background:#111;color:#f5f1e8;padding:30px"><main style="max-width:520px;margin:40px auto;border:1px solid #9b7b35;border-radius:18px;padding:26px"><h2 style="color:#d6b45b">${title}</h2><p>${msg}</p></main></body>`,{status,headers:{"Content-Type":"text/html; charset=utf-8","Cache-Control":"no-store"}});
const json=(body:Record<string,unknown>,status=200)=>new Response(JSON.stringify(body),{status,headers:{"Content-Type":"application/json","Cache-Control":"no-store"}});
const key=()=>{const old=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");if(old)return old;try{return JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS")??"{}").default??"";}catch{return "";}};
const hash=async(s:string)=>Array.from(new Uint8Array(await crypto.subtle.digest("SHA-256",new TextEncoder().encode(s))),b=>b.toString(16).padStart(2,"0")).join("");
async function confirm(token:string){
 if(!/^[a-f0-9]{64}$/.test(token))return {ok:false,status:400,message:"This confirmation link is invalid or expired."};
 const url=Deno.env.get("SUPABASE_URL")??"",secret=key();if(!url||!secret)return {ok:false,status:500,message:"Account deletion is temporarily unavailable."};
 const db=createClient(url,secret,{auth:{autoRefreshToken:false,persistSession:false}});
 const {data:userId,error:consumeErr}=await db.schema("private").rpc("consume_account_deletion_request",{p_token_hash:await hash(token)});
 if(consumeErr||typeof userId!=="string")return {ok:false,status:410,message:"This link is invalid, expired, or has already been used."};
 const {error:ordersErr}=await db.from("orders").update({user_id:null}).eq("user_id",userId);
 if(ordersErr){console.error("Order anonymization failed",{code:ordersErr.code});return {ok:false,status:500,message:"Deletion could not be completed. Contact support."};}
 for(const [table,column] of [["notifications","user_id"],["carts","user_id"],["wishlists","user_id"],["addresses","user_id"],["buyer_profiles","id"],["seller_profiles","id"],["profiles","id"]] as const){
  const {error}=await db.from(table).delete().eq(column,userId);if(error){console.error("Deletion cleanup failed",{table,code:error.code});return {ok:false,status:500,message:"Deletion could not be completed. Contact support."};}
 }
 const {error}=await db.auth.admin.deleteUser(userId);if(error){console.error("Auth deletion failed",{status:error.status});return {ok:false,status:500,message:"Deletion could not be completed. Contact support."};}
 return {ok:true,status:200,message:"Your MUDAY account and associated personal data have been deleted. Historical orders may remain anonymized."};
}
serve(async req=>{
 if(req.method==="GET"){
  const token=new URL(req.url).searchParams.get("token")??"";if(!/^[a-f0-9]{64}$/.test(token))return page("Invalid confirmation link","This link is invalid or expired.",400);
  const deep="muday://auth/account-deletion/confirm?token="+encodeURIComponent(token);
  return new Response(`<!doctype html><meta name="viewport" content="width=device-width,initial-scale=1"><title>MUDAY confirmation</title><body style="font:16px Arial;background:#111;color:#f5f1e8;padding:30px"><main style="max-width:520px;margin:40px auto;border:1px solid #9b7b35;border-radius:18px;padding:26px"><h2 style="color:#d6b45b">Confirm account deletion</h2><p>Open MUDAY to review and confirm. If it is not installed, confirm here in your browser.</p><a href="${deep}">Open MUDAY</a><form method="POST" style="margin-top:24px"><input type="hidden" name="token" value="${token}"><button>Confirm permanent deletion</button></form><p>This link expires in 30 minutes and works once. Ignore it if you did not request deletion.</p></main><script>setTimeout(()=>location.href=${JSON.stringify(deep)},250)</script></body>`,{headers:{"Content-Type":"text/html; charset=utf-8","Cache-Control":"no-store"}});
 }
 if(req.method!=="POST")return json({success:false,error:"Method not allowed"},405);
 try{
  const type=req.headers.get("content-type")??"";let token="";
  if(type.includes("application/json")){const b=await req.json().catch(()=>({}));token=typeof b.token==="string"?b.token:"";}
  else{const f=await req.formData().catch(()=>null);token=f?.get("token")?.toString()??"";}
  const result=await confirm(token);
  return type.includes("application/json")?json({success:result.ok,message:result.message},result.status):page(result.ok?"Account deleted":"Deletion not completed",result.message,result.status);
 }catch(e){console.error("Confirmation failed",e instanceof Error?e.name:"UnknownError");return json({success:false,error:"Account deletion could not be completed."},500);}
});