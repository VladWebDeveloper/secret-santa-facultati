import { createClient } from "https://esm.sh/@supabase/supabase-js@2.57.0";
const origin="https://vladwebdeveloper.github.io";
const headers={"Access-Control-Allow-Origin":origin,"Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"POST, OPTIONS","Content-Type":"application/json","Cache-Control":"no-store","Vary":"Origin"};
const reply=(value:unknown,status=200)=>new Response(JSON.stringify(value),{status,headers});
Deno.serve(async req=>{
 if(req.method==="OPTIONS")return new Response(null,{status:204,headers});
 if(req.method!=="POST")return reply({error:"Method not allowed"},405);
 try{
  const token=req.headers.get("Authorization")?.match(/^Bearer (\S+)$/i)?.[1];
  if(!token)return reply({error:"Autentificare necesară."},401);
  const client=createClient(Deno.env.get("SUPABASE_URL")!,Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,{auth:{persistSession:false,autoRefreshToken:false}});
  const {data:{user},error:authError}=await client.auth.getUser(token);
  if(authError||!user)return reply({error:"Autentificare necesară."},401);
  const {data:admin,error:adminError}=await client.from("admins").select("user_id").eq("user_id",user.id).maybeSingle();
  if(adminError||!admin)return reply({error:"Acces rezervat organizatorilor."},403);
  const body=await req.json();
  if(body.action==="list"){
   const {data,error}=await client.from("santa_password_requests").select("user_id,requested_at,last_generated_at,sent_at,participants(full_name,email)").is("sent_at",null).order("requested_at",{ascending:false});
   if(error)throw error;
   return reply({requests:data});
  }
  const id=body.user_id;
  if(typeof id!=="string"||!/^[0-9a-f-]{36}$/i.test(id))return reply({error:"Solicitare invalidă."},400);
  if(body.action==="sent"){
   const {data,error}=await client.from("santa_password_requests").update({sent_at:new Date().toISOString()}).eq("user_id",id).is("sent_at",null).not("last_generated_at","is",null).select("user_id");
   if(error||!data?.length)return reply({error:"Solicitare indisponibilă."},400);
   return reply({ok:true});
  }
  if(body.action!=="generate")return reply({error:"Acțiune invalidă."},400);
  const {data:request,error:requestError}=await client.from("santa_password_requests").select("user_id,participants(email)").eq("user_id",id).is("sent_at",null).maybeSingle();
  if(requestError||!request)return reply({error:"Solicitare indisponibilă."},404);
  const {data:account,error:accountError}=await client.auth.admin.getUserById(id);
  const participant=request.participants as unknown as {email:string};
  if(accountError||!account.user?.email||account.user.email.toLowerCase()!==participant?.email?.toLowerCase())return reply({error:"Emailul contului nu corespunde înscrierii. Verifică manual identitatea."},409);
  const now=new Date(), cutoff=new Date(now.getTime()-60000).toISOString();
  const {data:locked,error:lockError}=await client.from("santa_password_requests").update({last_generated_at:now.toISOString()}).eq("user_id",id).is("sent_at",null).or("last_generated_at.is.null,last_generated_at.lt."+cutoff).select("user_id");
  if(lockError||!locked?.length)return reply({error:"Așteaptă un minut înainte să generezi alt link."},429);
  const {data,error}=await client.auth.admin.generateLink({type:"recovery",email:account.user.email});
  if(error||!data?.properties?.hashed_token)return reply({error:"Linkul nu a putut fi generat. Reîncearcă peste un minut."},502);
  const url=origin+"/secret-santa-facultati/reset.html#token_hash="+encodeURIComponent(data.properties.hashed_token);
  return reply({email:account.user.email,url});
 }catch{return reply({error:"Serviciul de recuperare este temporar indisponibil."},500);}
});