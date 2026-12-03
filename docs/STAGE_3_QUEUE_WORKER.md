# Stage 3 — queued APK builds

## Delivered
- Private Storage bucket `mc-builds` (not public).
- Storage SELECT policy scopes downloads to the user's UUID folder.
- Edge Function `get-build-download` checks the caller's JWT and returns a five-minute signed URL only for an artifact visible to that user.
- GitHub Actions scheduled queue worker runs every five minutes and can also be started manually.
- `scripts/build_worker.py` claims one queued job, materializes its source snapshot, builds Java Gradle or .NET Android projects, uploads the APK to private Storage, writes artifact metadata, and updates job status.
- Worker rejects unsafe file paths and records failures in the job row.

## One-time GitHub Secrets setup (required)
The GitHub connector can commit workflow files but cannot create repository Actions secrets. In GitHub open:
`Settings → Secrets and variables → Actions → New repository secret`

Create:
1. `SUPABASE_URL` — Project URL from Supabase Project Settings → API.
2. `SUPABASE_SERVICE_ROLE_KEY` — server-only service role key from Supabase Project Settings → API.

Do not put the service role key in the Android app, source code, issue, or chat. It is only read by the GitHub-hosted worker. Rotate it immediately if it has ever been exposed.

After adding both secrets, run Actions → MultiCompiler queued APK worker → Run workflow.

## Supported input snapshot
`mc_projects.source_files` must be a JSON object mapping safe relative file paths to UTF-8 source strings. For Java it must contain a complete Android Gradle project. For C# it must contain a complete .NET Android project targeting `net8.0-android`.

## Honest limitations
- The current LÖVE2Droid client still does not save projects to Supabase or call the enqueue function. The backend endpoints and worker are ready, but the mobile button is not wired.
- Lua APK packaging is not implemented yet; the worker marks Lua jobs failed with an explicit explanation instead of generating a broken APK.
- The worker polls every five minutes, not instantly. A manual workflow run can process one queued job sooner.
- End-to-end APK download has not been tested because a real authenticated project snapshot and the two GitHub Actions secrets are not yet configured.
