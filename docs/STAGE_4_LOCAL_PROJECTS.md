# Stage 4 — local project management

## Delivered in the LÖVE2Droid client
- Three source tabs: Lua, Java, C#.
- SAVE writes `main.lua`, `Main.java`, and `Program.cs` into the app's writable LÖVE save directory under `projects/MyProject/`.
- OPEN loads the three source files back into the editor.
- NEW resets the editor to starter templates.
- BUILD saves the project before running the existing Lua syntax check or showing the Java/C# cloud-build-pending state.
- The current project is saved again when the app exits.

## Device storage
LÖVE's `love.filesystem` writes into the app-specific save directory. The project is local to this app install; it is not automatically visible as a normal Downloads folder ZIP. Uninstalling or clearing app data may remove it.

## Not delivered yet
- Project name input, project list, rename, delete, import/export ZIP.
- Supabase Auth UI/session persistence.
- Upload source snapshot to `mc_projects` and call `enqueue-build` from the phone.
- Poll build status and download signed APK using `get-build-download`.
- Lua-to-APK packaging adapter.
- Device-side Lua editor still appends typed characters; full cursor editing, selection, and touch text editing are not implemented.
