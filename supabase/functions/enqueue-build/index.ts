import { createClient } from "npm:@supabase/supabase-js@2.49.1";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
};

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") {
    return new Response(JSON.stringify({ error: "Method not allowed" }), { status: 405, headers: corsHeaders });
  }

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader?.startsWith("Bearer ")) {
      return new Response(JSON.stringify({ error: "Sign in is required" }), { status: 401, headers: corsHeaders });
    }

    const url = Deno.env.get("SUPABASE_URL");
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
    if (!url || !anonKey) throw new Error("Supabase function environment is incomplete");

    const supabase = createClient(url, anonKey, {
      global: { headers: { Authorization: authHeader } },
      auth: { persistSession: false, autoRefreshToken: false },
    });

    const token = authHeader.slice("Bearer ".length);
    const { data: userData, error: userError } = await supabase.auth.getUser(token);
    if (userError || !userData.user) {
      return new Response(JSON.stringify({ error: "Invalid session" }), { status: 401, headers: corsHeaders });
    }

    const body = await req.json();
    const projectId = typeof body.project_id === "string" ? body.project_id : "";
    const language = typeof body.language === "string" ? body.language : "";
    if (!/^[0-9a-f-]{36}$/i.test(projectId) || !["lua", "java", "csharp"].includes(language)) {
      return new Response(JSON.stringify({ error: "Invalid project_id or language" }), { status: 400, headers: corsHeaders });
    }

    const { data: project, error: projectError } = await supabase
      .from("mc_projects")
      .select("id, language, source_files")
      .eq("id", projectId)
      .maybeSingle();

    if (projectError) throw projectError;
    if (!project) {
      return new Response(JSON.stringify({ error: "Project not found or not owned by user" }), { status: 404, headers: corsHeaders });
    }
    if (project.language !== language) {
      return new Response(JSON.stringify({ error: "Language does not match project" }), { status: 400, headers: corsHeaders });
    }

    const { data: job, error: insertError } = await supabase
      .from("mc_build_jobs")
      .insert({
        user_id: userData.user.id,
        project_id: project.id,
        language,
        target: "apk",
        source_snapshot: project.source_files,
        status: "queued",
      })
      .select("id, status, created_at")
      .single();

    if (insertError) throw insertError;
    return new Response(JSON.stringify({ build: job, message: "Build request queued. The GitHub Actions worker checks the queue on its schedule." }), {
      status: 202,
      headers: corsHeaders,
    });
  } catch (error) {
    console.error("enqueue-build failed", error);
    return new Response(JSON.stringify({ error: "Unable to queue build" }), { status: 500, headers: corsHeaders });
  }
});