#!/usr/bin/env python3
"""Single-job Supabase queue worker; generates minimal Android shells for code snippets."""
import datetime, hashlib, json, os, pathlib, re, subprocess, sys, tempfile, urllib.parse, urllib.request

BASE = os.environ["SUPABASE_URL"].rstrip("/")
KEY = os.environ["SUPABASE_SERVICE_ROLE_KEY"]
HEADERS = {"apikey": KEY, "Authorization": f"Bearer {KEY}", "Content-Type": "application/json"}


def request(method, path, payload=None, extra=None, raw=None):
    data = raw if raw is not None else (json.dumps(payload).encode() if payload is not None else None)
    headers = dict(HEADERS)
    if extra:
        headers.update(extra)
    req = urllib.request.Request(BASE + path, data=data, headers=headers, method=method)
    with urllib.request.urlopen(req, timeout=90) as res:
        body = res.read()
        return json.loads(body) if body else None


def patch_job(job_id, payload, filters=""):
    return request("PATCH", f"/rest/v1/mc_build_jobs?id=eq.{job_id}{filters}", payload,
                   {"Prefer": "return=representation"})


def safe_write(root, files):
    for name, content in files.items():
        p = pathlib.PurePosixPath(name)
        if p.is_absolute() or ".." in p.parts or not p.parts:
            raise ValueError(f"Unsafe source path: {name}")
        if not isinstance(content, str):
            raise ValueError(f"Unsupported source file format: {name}")
        dest = root.joinpath(*p.parts)
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_text(content, encoding="utf-8")


def now_iso():
    return datetime.datetime.now(datetime.timezone.utc).isoformat()


def write_file(path, content):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8")


def prepare_java_project(root):
    source = root / "Main.java"
    if not source.exists():
        raise RuntimeError("Java snippet is missing Main.java.")
    java = source.read_text(encoding="utf-8")
    package_match = re.search(r"^\\s*package\\s+([A-Za-z_][\\w.]*)\\s*;", java, re.M)
    package = package_match.group(1) if package_match else "com.multicompiler.user"
    class_match = re.search(r"public\\s+class\\s+([A-Za-z_]\\w*)", java)
    if not class_match:
        class_match = re.search(r"class\\s+([A-Za-z_]\\w*)", java)
    if not class_match:
        raise RuntimeError("Java source must declare a class (normally public class Main).")
    class_name = class_match.group(1)
    if not re.search(r"static\\s+void\\s+main\\s*\\(", java):
        raise RuntimeError("Java snippet must contain static void main(String[] args).")
    if not package_match:
        java = f"package {package};\\n" + java

    java_dir = root / "app/src/main/java" / pathlib.Path(*package.split("."))
    write_file(java_dir / f"{class_name}.java", java)
    activity = """package com.multicompiler.app;
import android.app.Activity;
import android.os.Bundle;
import android.widget.TextView;
import android.view.ViewGroup;
import java.io.OutputStream;
import java.io.PrintStream;
import java.nio.charset.StandardCharsets;
import PACKAGE.CLASS_NAME;

public class MainActivity extends Activity {
  private TextView output;
  @Override public void onCreate(Bundle state) {
    super.onCreate(state);
    output = new TextView(this);
    output.setText("MultiCompiler\\n");
    output.setTextSize(16);
    output.setPadding(24, 32, 24, 32);
    setContentView(output, new ViewGroup.LayoutParams(-1, -1));
    PrintStream stream = new PrintStream(new OutputStream() {
      @Override public void write(int value) {
        final String text = new String(new byte[]{(byte)value}, StandardCharsets.UTF_8);
        runOnUiThread(() -> output.append(text));
      }
    }, true);
    System.setOut(stream);
    System.setErr(stream);
    new Thread(() -> {
      try { CLASS_NAME.main(new String[0]); }
      catch (Throwable error) { error.printStackTrace(); }
    }).start();
  }
}
""".replace("PACKAGE.CLASS_NAME", package + "." + class_name).replace("CLASS_NAME.main", class_name + ".main")
    write_file(root / "app/src/main/java/com/multicompiler/app/MainActivity.java", activity)
    write_file(root / "settings.gradle", """pluginManagement { repositories { google(); mavenCentral(); gradlePluginPortal() } }
dependencyResolutionManagement { repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS); repositories { google(); mavenCentral() } }
rootProject.name = 'MultiCompilerGenerated'
include ':app'
""")
    write_file(root / "build.gradle", """plugins {
    id 'com.android.application' version '8.6.1' apply false
}
""")
    write_file(root / "gradle.properties", "org.gradle.jvmargs=-Xmx2g -Dfile.encoding=UTF-8\\nandroid.useAndroidX=true\\n")
    write_file(root / "app/build.gradle", """plugins { id 'com.android.application' }
android {
    namespace 'com.multicompiler.app'
    compileSdk 35
    defaultConfig {
        applicationId 'com.multicompiler.generated'
        minSdk 23
        targetSdk 35
        versionCode 1
        versionName '1.0'
    }
}
""")
    write_file(root / "app/src/main/AndroidManifest.xml", """<manifest xmlns:android="http://schemas.android.com/apk/res/android">
  <application android:label="MultiCompiler App" android:theme="@android:style/Theme.Material.Light.NoActionBar">
    <activity android:name="com.multicompiler.app.MainActivity" android:exported="true">
      <intent-filter><action android:name="android.intent.action.MAIN"/><category android:name="android.intent.category.LAUNCHER"/></intent-filter>
    </activity>
  </application>
</manifest>
""")
    source.unlink()


def prepare_csharp_project(root):
    source = root / "Program.cs"
    if not source.exists():
        raise RuntimeError("C# snippet is missing Program.cs.")
    user_code = source.read_text(encoding="utf-8")
    if not re.search(r"static\\s+(async\\s+)?(void|Task)\\s+Main\\s*\\(", user_code):
        raise RuntimeError("C# snippet must contain static void Main() or static Task Main().")
    write_file(root / "MultiCompiler.Generated.csproj", """<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <TargetFramework>net8.0-android</TargetFramework>
    <OutputType>Exe</OutputType>
    <ApplicationId>com.multicompiler.generated</ApplicationId>
    <ApplicationTitle>MultiCompiler App</ApplicationTitle>
    <ApplicationVersion>1</ApplicationVersion>
    <ApplicationDisplayVersion>1.0</ApplicationDisplayVersion>
    <SupportedOSPlatformVersion>23</SupportedOSPlatformVersion>
    <AndroidPackageFormat>apk</AndroidPackageFormat>
    <ImplicitUsings>enable</ImplicitUsings>
    <Nullable>disable</Nullable>
  </PropertyGroup>
</Project>
""")
    activity = """using Android.App;
using Android.OS;
using Android.Widget;
using System.Reflection;
using System.Text;
using System.IO;

namespace MultiCompiler.Generated;

[Activity(Label = "MultiCompiler App", MainLauncher = true, Exported = true)]
public class MainActivity : Activity
{
    TextView output;
    protected override void OnCreate(Bundle savedInstanceState)
    {
        base.OnCreate(savedInstanceState);
        output = new TextView(this) { Text = "MultiCompiler\\n", TextSize = 16 };
        output.SetPadding(24, 32, 24, 32);
        SetContentView(output);
        Console.SetOut(new UiWriter(this, output));
        Console.SetError(new UiWriter(this, output));
        Task.Run(() =>
        {
            try
            {
                var entry = Assembly.GetExecutingAssembly().GetTypes()
                    .Select(t => t.GetMethod("Main", BindingFlags.Public | BindingFlags.NonPublic | BindingFlags.Static))
                    .FirstOrDefault(m => m != null);
                if (entry == null) throw new Exception("No static Main method found.");
                var args = entry.GetParameters().Length == 0 ? null : new object[] { Array.Empty<string>() };
                entry.Invoke(null, args);
            }
            catch (Exception ex) { Console.Error.WriteLine(ex); }
        });
    }

    sealed class UiWriter : TextWriter
    {
        readonly Activity activity; readonly TextView view;
        public UiWriter(Activity a, TextView v) { activity = a; view = v; }
        public override Encoding Encoding => Encoding.UTF8;
        public override void Write(char value) => activity.RunOnUiThread(() => view.Append(value.ToString()));
        public override void Write(string value) => activity.RunOnUiThread(() => view.Append(value));
    }
}
"""
    write_file(root / "MainActivity.cs", activity)


def build_java(root):
    if not (root / "settings.gradle").exists() and not (root / "settings.gradle.kts").exists():
        prepare_java_project(root)
    gradlew = root / "gradlew"
    if gradlew.exists():
        gradlew.chmod(0o755)
        cmd = [str(gradlew), "--no-daemon", "assembleDebug"]
    else:
        cmd = ["gradle", "--no-daemon", "assembleDebug"]
    subprocess.run(cmd, cwd=root, check=True, timeout=1800)


def build_csharp(root):
    projects = list(root.rglob("*.csproj"))
    if not projects:
        prepare_csharp_project(root)
        projects = list(root.rglob("*.csproj"))
    subprocess.run(["dotnet", "publish", str(projects[0]), "-f", "net8.0-android", "-c", "Release", "-p:AndroidPackageFormat=apk"],
                   cwd=root, check=True, timeout=2400)


def main():
    jobs = request("GET", "/rest/v1/mc_build_jobs?status=eq.queued&select=id,user_id,project_id,language,source_snapshot&order=created_at.asc&limit=1")
    if not jobs:
        print("Queue empty.")
        return 0
    job = jobs[0]
    claimed = patch_job(job["id"], {"status": "running", "started_at": now_iso()}, "&status=eq.queued")
    if not claimed:
        print("Job was claimed by another worker.")
        return 0
    try:
        lang = job["language"]
        if lang == "lua":
            raise RuntimeError("Lua-to-APK packaging needs the Android LÖVE runtime template and signing setup; Lua syntax validation is supported separately.")
        if lang not in ("java", "csharp"):
            raise RuntimeError("Unsupported language.")
        with tempfile.TemporaryDirectory() as td:
            root = pathlib.Path(td) / "project"
            root.mkdir()
            safe_write(root, job.get("source_snapshot") or {})
            if lang == "java":
                build_java(root)
            else:
                build_csharp(root)
            apks = list(root.rglob("*.apk"))
            if not apks:
                raise RuntimeError("Build finished without an APK output.")
            apk = apks[0]
            rel = f'{job["user_id"]}/{job["id"]}/{apk.name}'
            raw = apk.read_bytes()
            encoded = urllib.parse.quote(rel, safe="/")
            request("POST", f"/storage/v1/object/mc-builds/{encoded}", None,
                    {"Content-Type": "application/vnd.android.package-archive", "x-upsert": "true"}, raw)
            digest = hashlib.sha256(raw).hexdigest()
            request("POST", "/rest/v1/mc_artifacts", {
                "user_id": job["user_id"], "build_id": job["id"], "file_name": apk.name,
                "storage_bucket": "mc-builds", "storage_path": rel, "size_bytes": len(raw), "sha256": digest
            }, {"Prefer": "return=minimal"})
        patch_job(job["id"], {"status": "succeeded", "finished_at": now_iso()})
        print("Build succeeded:", job["id"])
    except Exception as exc:
        msg = str(exc)[:1800]
        patch_job(job["id"], {"status": "failed", "error_message": msg, "finished_at": now_iso()})
        print("Build failed:", msg, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
