import { createClient } from "npm:@supabase/supabase-js@2.95.0";
const corsHeaders = {"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, apikey, content-type","Access-Control-Allow-Methods":"GET, POST, DELETE, OPTIONS","Content-Type":"application/json"};
function reply(body: unknown, status=200) { return new Response(JSON.stringify(body), {status, headers:corsHeaders}); }
Deno.serve(async (req: Request) => {
  if (req.method==="OPTIONS") return new Response("ok",{headers:corsHeaders});
  const authHeader=req.headers.get("Authorization")??"";
  if (!authHeader.startsWith("Bearer ")) return reply({error:"A signed-in Supabase session is required."},401);
  const url=Deno.env.get("SUPABASE_URL"), key=Deno.env.get("SUPABASE_ANON_KEY");
  if (!url||!key) return reply({error:"Server configuration is incomplete."},500);
  const supabase=createClient(url,key,{global:{headers:{Authorization:authHeader}},auth:{persistSession:false,autoRefreshToken:false}});
  const token=authHeader.slice(7);
  const {data:authData,error:authError}=await supabase.auth.getUser(token);
  if (authError||!authData.user) return reply({error:"Invalid or expired session."},401);
  const userId=authData.user.id;
  if (req.method==="GET") {
    const {data,error}=await supabase.from("mc_projects").select("id,name,language,source_files,created_at,updated_at").order("updated_at",{ascending:false});
    if(error) return reply({error:error.message},400);
    return reply({projects:data??[]});
  }
  if (req.method==="POST") {
    let body:Record<string,unknown>; try { body=await req.json(); } catch { return reply({error:"Request body must be valid JSON."},400); }
    const name=typeof body.name==="string"?body.name.trim():"", language=body.language, files=body.source_files, id=typeof body.id==="string"?body.id:null;
    if(!name||name.length>80) return reply({error:"Project name must be 1–80 characters."},400);
    if(!["lua","java","csharp"].includes(String(language))) return reply({error:"Language must be lua, java, or csharp."},400);
    if(!files||typeof files!=="object"||Array.isArray(files)) return reply({error:"source_files must be a JSON object."},400);
    if(new TextEncoder().encode(JSON.stringify(files)).length>500000) return reply({error:"Project source snapshot exceeds 500 KB."},413);
    const values={name,language,source_files:files,updated_at:new Date().toISOString()};
    const result=id
      ? await supabase.from("mc_projects").update(values).eq("id",id).select("id,name,language,source_files,created_at,updated_at").single()
      : await supabase.from("mc_projects").insert({...values,user_id:userId}).select("id,name,language,source_files,created_at,updated_at").single();
    if(result.error) return reply({error:result.error.message},400);
    return reply({project:result.data},id?200:201);
  }
  if(req.method==="DELETE") {
    let body:Record<string,unknown>; try { body=await req.json(); } catch { return reply({error:"Request body must be valid JSON."},400); }
    if(typeof body.id!=="string") return reply({error:"Project id is required."},400);
    const {error}=await supabase.from("mc_projects").delete().eq("id",body.id);
    if(error) return reply({error:error.message},400);
    return reply({deleted:true});
  }
  return reply({error:"Method not allowed."},405);
});
