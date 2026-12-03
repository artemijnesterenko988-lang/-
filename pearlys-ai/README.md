# Pearlys AI — Lua / LÖVE2Droid

Mobile AI assistant client for the existing MultiCompiler repository. This app lives in its own directory and does not replace the existing IDE.

## Backend
- Supabase Auth email/password.
- User-owned chats, messages, memories and documents protected by RLS.
- ai-chat Edge Function calls an OpenAI-compatible chat API and embedding API.
- pgvector retrieval uses 1536-dimensional embeddings.
- The LLM API key is only a Supabase Edge Function secret.
- Edge Function supports SSE; the mobile client uses LuaSec's streaming sink when available and renders deltas. This is synchronous streaming: the UI can redraw between chunks, but input is blocked while the HTTPS request is active.

## Required Edge Function secrets
Set these in Supabase Dashboard → Edge Functions → Secrets:
- LLM_API_KEY: your provider API key.
- LLM_BASE_URL: provider's OpenAI-compatible base URL, e.g. https://api.openai.com/v1.
- LLM_MODEL: chat model id, e.g. gpt-4o-mini.
- LLM_EMBEDDING_MODEL: embedding model compatible with 1536 dimensions, e.g. text-embedding-3-small.

Supabase supplies SUPABASE_URL and SUPABASE_ANON_KEY or SUPABASE_PUBLISHABLE_KEYS. Never put a secret/service-role key in the app.

## Client configuration
The current Pearlys project URL and publishable key are already in net/config.lua. The publishable key is public and safe to ship only with RLS enabled. If the project is changed or the key is rotated, update those two values. Never use a secret key here.

## Android runtime notes
The client uses LuaSec + LuaSocket (ssl.https and ltn12) for HTTPS and SSE, plus the included JSON module. The presence of native Lua modules depends on the LÖVE2Droid build. A stock runtime may not include them. If absent, the app displays a diagnostic and uses no network.
The streaming path redraws on each received SSE chunk but is synchronous; the UI may not accept input until the response completes. Device testing is required.
Session JSON is stored in the app-private LÖVE save directory. It is not Android Keystore encryption; sign out on shared devices.
The built-in LÖVE font is used. Confirm Russian glyphs on the target Android runtime; replace it with a bundled Cyrillic TTF if needed.

## Run
Open the pearlys-ai directory as a LÖVE project in LÖVE2Droid. main.lua and conf.lua must be at the project root.
