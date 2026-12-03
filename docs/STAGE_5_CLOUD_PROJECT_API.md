# Stage 5 — Supabase account and cloud project API

## Delivered
- Deployed Edge Function `project-sync` at `/functions/v1/project-sync`.
- JWT verification is enabled (`verify_jwt=true`).
- The handler validates the caller with `auth.getUser(token)`.
- Database operations use the caller's Authorization header and the normal anon/publishable key, so existing RLS policies remain active.
- GET lists only the signed-in user's projects.
- POST creates or updates a project with name, language and source_files.
- DELETE removes a project by id; RLS limits this to the owner.
- Source snapshots are limited to 500 KB and accepted languages are lua, java and csharp.
- No service_role key is shipped to the app or used by this endpoint.

## API contract
Base URL: `https://dbnjzsojaykewhrcfatv.supabase.co/functions/v1/project-sync`

Every request must send:
- `Authorization: Bearer <Supabase access_token>`
- `apikey: <project publishable/anon key>`
- `Content-Type: application/json` for POST and DELETE.

Methods:
- GET — returns `{ "projects": [...] }`
- POST create — `{ "name": "MyProject", "language": "lua", "source_files": { "main.lua": "..." } }`
- POST update — same body plus `"id": "<project uuid>"`
- DELETE — `{ "id": "<project uuid>" }`

## Verified
- Function deployment reports ACTIVE with JWT verification enabled.
- Database policy inspection confirms SELECT, INSERT, UPDATE and DELETE policies on `mc_projects` are all scoped to `auth.uid() = user_id`.
- A live signed-in phone round-trip has not yet been performed.

## Remaining before the app can sync
The LÖVE2Droid client still needs an HTTPS transport implementation and login/session UI. LÖVE does not provide a portable HTTPS request API in its core; the client must bundle a compatible TLS HTTP module or a small Android-native bridge. Until that is present, do not claim that cloud sync works from the phone.
