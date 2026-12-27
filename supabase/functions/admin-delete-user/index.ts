import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
const cors={"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, apikey, x-client-info, content-type","Access-Control-Allow-Methods":"POST, OPTIONS"};
const json=(body:Record<string,unknown>,status=200)=>new Response(JSON.stringify(body),{status,headers:{...cors,"Content-Type":"application/json"}});
const key=()=>{const old=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");if(old)return old;try{return JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS")??"{}").default??"";}catch{return "";}};
serve(async req=>{
 if(req.method==="OPTIONS")return new Response("ok",{headers:cors});
 if(req.method!=="POST")return json({success:false,error:"Method not allowed"},405);
 try{
  const url=Deno.env.get("SUPABASE_URL")??"",secret=key();if(!url||!secret)return json({success:false,error:"Account administration is not configured."},500);
  const auth=(req.headers.get("Authorization")??"").replace(/^Bearer\s+/i,"");if(!auth)return json({success:false,error:"Not authenticated"},401);
  const admin=createClient(url,secret,{auth:{autoRefreshToken:false,persistSession:false}});
  const {data:{user:requester},error:authError}=await admin.auth.getUser(auth);
  if(authError||!requester)return json({success:false,error:"Not authenticated"},401);
  const body=await req.json().catch(()=>({}));
  const target=typeof body.userId==="string"?body.userId:requester.id;
  if(target!==requester.id){
   const {data:profile,error}=await admin.from("profiles").select("role").eq("id",requester.id).maybeSingle();
   if(error||profile?.role?.toString().toLowerCase()!=="admin")return json({success:false,error:"Admin permission required"},403);
  }
  const {error:ordersErr}=await admin.from("orders").update({user_id:null}).eq("user_id",target);
  if(ordersErr)return json({success:false,error:"Account deletion could not be completed."},500);
  for(const [table,column] of [["notifications","user_id"],["carts","user_id"],["wishlists","user_id"],["addresses","user_id"],["buyer_profiles","id"],["seller_profiles","id"],["profiles","id"]] as const){
   const {error}=await admin.from(table).delete().eq(column,target);
   if(error){console.error("Admin account cleanup failed",{table,code:error.code});return json({success:false,error:"Account deletion could not be completed."},500);}
  }
  const {error}=await admin.auth.admin.deleteUser(target);
  if(error)return json({success:false,error:"Account deletion could not be completed."},500);
  return json({success:true,userId:target});
 }catch(e){console.error("Admin deletion failed",e instanceof Error?e.name:"UnknownError");return json({success:false,error:"Account deletion could not be completed."},500);}
});