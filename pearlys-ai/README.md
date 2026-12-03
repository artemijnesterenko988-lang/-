# Pearlys AI — Lua / LÖVE2Droid

Mobile AI assistant client for the existing MultiCompiler repository. This app lives in its own directory and does not replace the existing IDE.

Backend: Supabase Auth email/password; user-owned chats, messages, memories and documents protected by RLS; ai-chat Edge Function; OpenAI-compatible chat and embeddings API; pgvector with 1536 dimensions.

Set Edge Function secrets in Supabase Dashboard → Edge Functions → Secrets:
- LLM_API_KEY: provider API key.
- LLM_BASE_URL: OpenAI-compatible base URL, e.g. https://api.openai.com/v1.
- LLM_MODEL: chat model id, e.g. gpt-4o-mini.
- LLM_EMBEDDING_MODEL: embedding model compatible with 1536 dimensions, e.g. text-embedding-3-small.

Supabase supplies SUPABASE_URL and SUPABASE_ANON_KEY or SUPABASE_PUBLISHABLE_KEYS. Never put a secret/service-role key in the app.

Set project URL and publishable key in net/config.lua. The public key is safe to ship only with RLS enabled.

Android runtime: the client uses LuaSec + LuaSocket and the included JSON module. The presence of native Lua modules depends on the LÖVE2Droid build. A stock runtime may not include them. The app detects missing modules and displays a diagnostic.

The client currently uses request/response HTTP; it does not display token-by-token SSE streaming. The Edge Function supports SSE for a future streaming transport. Do not describe the current Android client as live-streaming until transport is verified on-device.

Session JSON is stored in the app-private LÖVE save directory. It is not Android Keystore encryption; sign out on shared devices.

Open the pearlys-ai directory as a LÖVE project in LÖVE2Droid. main.lua and conf.lua must be at the project root.