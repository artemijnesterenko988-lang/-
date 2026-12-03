import { createClient } from "npm:@supabase/supabase-js@2.49.1";

const headers = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
};

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers });
  if (req.method !== "POST") return new Response(JSON.stringify({error:"Method not allowed"}), {status:405,headers});
  const auth = req.headers.get("Authorization");
  if (!auth?.startsWith("Bearer ")) return new Response(JSON.stringify({error:"Sign in required"}),{status:401,headers});
  try {
    const client = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_ANON_KEY")!, {
      global:{headers:{Authorization:auth}},
      auth:{persistSession:false,autoRefreshToken:false},
    });
    const token = auth.slice(7);
    const {data:userData,error:userError}=await client.auth.getUser(token);
    if(userError || !userData.user) return new Response(JSON.stringify({error:"Invalid session"}),{status:401,headers});
    const body=await req.json();
    const buildId=typeof body.build_id==="string"?body.build_id:"";
    if(!/^[0-9a-f-]{36}$/i.test(buildId)) return new Response(JSON.stringify({error:"Invalid build_id"}),{status:400,headers});
    const {data:artifact,error}=await client.from("mc_artifacts").select("file_name,storage_bucket,storage_path").eq("build_id",buildId).maybeSingle();
    if(error) throw error;
    if(!artifact) return new Response(JSON.stringify({error:"APK not found"}),{status:404,headers});
    const {data:signed,error:signError}=await client.storage.from(artifact.storage_bucket).createSignedUrl(artifact.storage_path,300, {download:artifact.file_name});
    if(signError) throw signError;
    return new Response(JSON.stringify({file_name:artifact.file_name,download_url:signed.signedUrl,expires_in:300}),{status:200,headers});
  } catch(e) {
    console.error("get-build-download failed",e);
    return new Response(JSON.stringify({error:"Unable to create download link"}),{status:500,headers});
  }
});