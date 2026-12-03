# LÖVE2Droid cloud setup

The client adapter prefers the native `https` module bundled with LÖVE 12.0 and includes `json.lua` in this folder, so no separate LuaSec/LuaSocket/dkjson install is needed on a compatible LÖVE 12 runtime. Older LÖVE runtimes can use the optional LuaSec + LuaSocket fallback only if those Android native modules are already installed.

## Public key
Copy `cloud_config.example.lua` to `cloud_config.lua` and set the Supabase project's PUBLIC publishable key (or legacy anon key). Never use a secret/service_role key in the app or repository.

## Adapter API
- `Cloud.signUp(email,password)`
- `Cloud.signIn(email,password)`
- `Cloud.listProjects()`
- `Cloud.saveProject({name=...,language="lua"|"java"|"csharp",source_files={...}})`
- `Cloud.deleteProject(id)`
- `Cloud.enqueueBuild(projectId, language)`
- `Cloud.getBuild(buildId)`
- `Cloud.getBuildDownload(buildId)`
- `Cloud.signOut()`

Signup may require email confirmation, depending on Supabase Auth settings. Access and refresh tokens are held in memory only in this iteration. They are not written to disk; users must sign in again after restarting the app.

## Not yet complete
The editor now includes an account screen, cloud save, BUILD queue, STATUS check and signed-URL open action. It has not been tested on the target Android device. Cloud requests require either LÖVE 12's native `https` module or the legacy LuaSec fallback, plus the publishable key in `cloud_config.lua`. Android registration still needs a real-device test.
