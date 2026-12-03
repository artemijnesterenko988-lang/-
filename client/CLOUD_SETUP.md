# LÖVE2Droid cloud setup

The client adapter requires LuaSocket, LuaSec (`ssl.https`), lua-ltn12 and dkjson to be available inside the Android LÖVE runtime. Core LÖVE does not provide HTTPS. Desktop LuaRocks packages are not necessarily compatible with Android; native modules must match the phone ABI and the installed LÖVE2Droid runtime.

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
The editor now includes an account screen, cloud save, BUILD queue, STATUS check and signed-URL open action. It has not been tested on the target Android device. Cloud requests will fail until the HTTPS dependencies and `cloud_config.lua` are available in the LÖVE2Droid runtime.
