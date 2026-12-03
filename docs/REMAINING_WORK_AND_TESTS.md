# MultiCompiler — remaining work and test checklist

## Implemented in repository
- LÖVE2Droid editor with local SAVE / OPEN / NEW.
- Supabase Auth email/password signup and sign-in adapter.
- Supabase refresh-token exchange (in-memory only), sign-out.
- Cloud project save/list/delete API adapter.
- Mobile editor account screen and cloud save action.
- BUILD for Java/C# calls authenticated `enqueue-build`.
- STATUS reads the user's build row; when succeeded it requests a signed APK URL and opens it externally.
- Supabase Edge Functions are JWT-protected; project data is scoped by RLS.
- GitHub Actions queue worker polls the database every five minutes.
- Worker UTC timestamp helper corrected.

## Required on the Android phone
The installed LÖVE2Droid build must provide Android-compatible versions of:
- `ssl.https` (LuaSec)
- `ltn12` (LuaSocket)
- `dkjson`

The app catches a missing-module error and remains in local mode. Desktop LuaRocks packages are not necessarily compatible with Android. This runtime dependency has not been verified on the user's phone.

## GitHub Actions secrets
Set these repository Actions secrets:
- `SUPABASE_URL`
- `SUPABASE_SERVICE_ROLE_KEY`

Never paste the service-role key into chat, mobile config, or source code. The mobile app uses only the public publishable key.

## Important limits
- Session refresh token is not persisted to disk; signing in again after app restart is required.
- The cloud list is printed to the console; there is not yet a full visual project browser/import workflow.
- Java and C# APK worker expects a complete Android Gradle or .NET Android project snapshot. The simple starter source tabs alone are not complete buildable Android projects.
- Lua syntax check works in the client, but LÖVE Android APK packaging has not been implemented.
- No end-to-end physical-device test has been completed. Do not treat APK compilation/download as verified until a real job completes and the APK installs.

## Manual acceptance test
1. Open `client/` in LÖVE2Droid.
2. Tap ACCOUNT, register or sign in.
3. Save a project to cloud.
4. Confirm the project appears in Supabase `mc_projects` for the account.
5. For a complete Java/.NET Android project, tap BUILD.
6. Confirm a queued job becomes running and then succeeded/failed.
7. Tap STATUS after success and install the downloaded APK.
