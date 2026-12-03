# MultiCompiler build pipeline

## Current stage
- Mobile client: Lua + LÖVE2Droid editor prototype.
- Backend data model: Supabase tables for projects, build jobs, and APK artifact metadata.
- CI: GitHub Actions Lua syntax validation.
- UI concept: editable Figma screen.

## Planned request flow
1. The authenticated client saves source files to `mc_projects.source_files`.
2. The client creates an owned `mc_build_jobs` row with a source snapshot.
3. A trusted server-side worker validates the request and starts a GitHub Actions workflow.
4. The worker updates job state and stores the APK in a private Supabase Storage bucket.
5. The worker inserts metadata into `mc_artifacts`; the client requests a short-lived signed download URL.

## Security requirements
- Never ship Supabase service-role/secret keys or GitHub tokens in the Android app.
- RLS is enabled on all three public tables; user policies scope rows to `auth.uid()`.
- GitHub Actions dispatch and artifact upload must happen from a trusted server/Edge Function.
- Do not let a client submit arbitrary workflow names, repository paths, or shell commands.
- Validate file count, path traversal, source size, language, and target before building.
- Store build artifacts in a private bucket and issue short-lived signed URLs.

## Current APK worker implementation
- The queue worker polls Supabase every five minutes and can also be run manually.
- Java snippets with a `Main.java` class and `static void main(String[] args)` are wrapped in a generated minimal Android Gradle app.
- C# snippets with `Program.cs` and a static `Main` method are wrapped in a generated .NET Android app.
- APKs are uploaded to the private `mc-builds` bucket and exposed through short-lived signed URLs.
- Lua syntax validation is available in the client. Lua-to-APK packaging is still not implemented; it needs a compatible LÖVE Android runtime template and signing configuration.
- The worker requires GitHub Actions secret `SUPABASE_SERVICE_ROLE_KEY` (the public project URL is configured in the workflow). Add it in GitHub → repository Settings → Secrets and variables → Actions → New repository secret. Copy the service-role/secret key from Supabase Project Settings → API Keys. Never put this key in the mobile client or send it in chat.
- Android runtime registration still depends on LuaSec/LuaSocket/dkjson being available in the installed LÖVE2Droid runtime; desktop CI cannot verify those Android native modules.

