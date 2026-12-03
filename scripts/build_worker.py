#!/usr/bin/env python3
"""Single-job Supabase queue worker. Secrets are supplied only by GitHub Actions."""
import datetime, hashlib, json, os, pathlib, subprocess, sys, tempfile, urllib.error, urllib.parse, urllib.request

BASE = os.environ["SUPABASE_URL"].rstrip("/")
KEY = os.environ["SUPABASE_SERVICE_ROLE_KEY"]
HEADERS = {"apikey": KEY, "Authorization": f"Bearer {KEY}", "Content-Type": "application/json"}

def request(method, path, payload=None, extra=None, raw=None):
    data = raw if raw is not None else (json.dumps(payload).encode() if payload is not None else None)
    h = dict(HEADERS)
    if extra: h.update(extra)
    req = urllib.request.Request(BASE + path, data=data, headers=h, method=method)
    with urllib.request.urlopen(req, timeout=90) as res:
        body = res.read()
        return json.loads(body) if body else None

def patch_job(job_id, payload, filters=""):
    return request("PATCH", f"/rest/v1/mc_build_jobs?id=eq.{job_id}{filters}", payload,
                   {"Prefer":"return=representation"})

def safe_write(root, files):
    for name, content in files.items():
        p = pathlib.PurePosixPath(name)
        if p.is_absolute() or ".." in p.parts or not p.parts:
            raise ValueError(f"Unsafe source path: {name}")
        dest = root.joinpath(*p.parts)
        dest.parent.mkdir(parents=True, exist_ok=True)
        if isinstance(content, str):
            dest.write_text(content, encoding="utf-8")
        else:
            raise ValueError(f"Unsupported source file format: {name}")

def now_iso():
    return datetime.datetime.now(datetime.timezone.utc).isoformat()

def main():
    jobs = request("GET", "/rest/v1/mc_build_jobs?status=eq.queued&select=id,user_id,project_id,language,source_snapshot&order=created_at.asc&limit=1")
    if not jobs:
        print("Queue empty.")
        return 0
    job = jobs[0]
    claimed = patch_job(job["id"], {"status":"running","started_at":now_iso()}, "&status=eq.queued")
    if not claimed:
        print("Job was claimed by another worker.")
        return 0
    try:
        lang = job["language"]
        if lang == "lua":
            raise RuntimeError("Lua-to-APK template is not yet configured. Lua syntax validation is available; APK packaging is the next adapter.")
        if lang not in ("java", "csharp"):
            raise RuntimeError("Unsupported language.")
        with tempfile.TemporaryDirectory() as td:
            root = pathlib.Path(td) / "project"
            root.mkdir()
            safe_write(root, job.get("source_snapshot") or {})
            if lang == "java":
                gradlew = root / "gradlew"
                if gradlew.exists():
                    gradlew.chmod(0o755)
                    cmd = [str(gradlew), "--no-daemon", "assembleDebug"]
                else:
                    cmd = ["gradle", "--no-daemon", "assembleDebug"]
                subprocess.run(cmd, cwd=root, check=True, timeout=1800)
            else:
                projects = list(root.rglob("*.csproj"))
                if not projects:
                    raise RuntimeError("No .csproj found in source snapshot.")
                subprocess.run(["dotnet","publish",str(projects[0]),"-f","net8.0-android","-c","Release"],cwd=root,check=True,timeout=2400)
            apks = list(root.rglob("*.apk"))
            if not apks:
                raise RuntimeError("Build finished without an APK output.")
            apk = apks[0]
            rel = f'{job["user_id"]}/{job["id"]}/{apk.name}'
            raw = apk.read_bytes()
            encoded = urllib.parse.quote(rel, safe="/")
            request("POST", f"/storage/v1/object/mc-builds/{encoded}", None,
                    {"Content-Type":"application/vnd.android.package-archive","x-upsert":"true"}, raw)
            digest = hashlib.sha256(raw).hexdigest()
            request("POST", "/rest/v1/mc_artifacts", {
                "user_id":job["user_id"],"build_id":job["id"],"file_name":apk.name,
                "storage_bucket":"mc-builds","storage_path":rel,"size_bytes":len(raw),"sha256":digest
            }, {"Prefer":"return=minimal"})
        patch_job(job["id"], {"status":"succeeded","finished_at":now_iso()})
        print("Build succeeded:", job["id"])
    except Exception as exc:
        msg = str(exc)[:1800]
        patch_job(job["id"], {"status":"failed","error_message":msg,"finished_at":now_iso()})
        print("Build failed:", msg, file=sys.stderr)
        return 1
    return 0

if __name__ == "__main__":
    sys.exit(main())
