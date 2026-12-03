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

## Actual APK support status
The current workflow only validates Lua syntax. APK compilation is not yet wired to the mobile BUILD button.
- Java: requires a complete Android Gradle project and Android SDK.
- C#: requires a .NET Android project and matching .NET Android workload.
- Lua: requires an Android LÖVE runtime/template and app metadata/signing configuration.
A generic source folder cannot be safely turned into a working APK without those project inputs.
