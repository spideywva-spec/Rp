#!/usr/bin/env python3
"""Full repository and Black Russia iOS bundle audit. Read-only; never modifies IPA."""
import hashlib, json, os, plistlib, re, subprocess, sys
from pathlib import Path
from urllib.parse import urlsplit

ROOT = Path(".")
OUT = Path("build/full-audit")
OUT.mkdir(parents=True, exist_ok=True)
APP = ROOT / "extracted/com.blackhub.bronline_v1.107.0_und3fined/Payload/BrBase.app"
manifest, dirs, configs, binaries, endpoint_hits, errors = [], [], [], [], [], []
URL = re.compile(r"https?://[^\s\x00\"'<>]{5,}", re.I)
HOST = re.compile(r"(?i)(?:[a-z0-9-]+\.)+[a-z]{2,}|(?:\d{1,3}\.){3}\d{1,3}(?::\d{1,5})?")
KEY = re.compile(r"(?i)(api|auth|login|token|server|endpoint|cdn|socket|websocket|grpc|blackhub|blackrussia|bronline|update|launcher|gateway|session|matchmaking|connect|host|port)")
SECRET_KEY = re.compile(r"(?i)(password|passwd|secret|token|credential|authorization|api[_-]?key|private[_-]?key|access[_-]?key|refresh[_-]?token|cookie|session|user(name)?)")
SECRET_TEXT = re.compile(r"(?i)(password|passwd|secret|token|credential|authorization|api[_-]?key|private[_-]?key|access[_-]?key|refresh[_-]?token|cookie|session|user(name)?)([\"'\\s:=]+)[^\\s,;'\"<>]+")

def sha(p):
    h=hashlib.sha256()
    with p.open("rb") as f:
        for chunk in iter(lambda:f.read(1024*1024),b""): h.update(chunk)
    return h.hexdigest()

def redact(value, key=""):
    if SECRET_KEY.search(str(key)):
        return "<REDACTED>"
    if isinstance(value, dict):
        return {k: redact(v, k) for k, v in value.items()}
    if isinstance(value, list):
        return [redact(v) for v in value]
    if isinstance(value, str):
        return redact_text(value)
    return value

def redact_text(value):
    return SECRET_TEXT.sub(lambda m: m.group(1) + m.group(3) + "<REDACTED>", value)

def safe_url(s):
    try:
        u=urlsplit(s)
        return f"{u.scheme}://{u.netloc.split('@')[-1]}{u.path}"[:350]
    except Exception: return "<URL_REDACTED>"

for base, ds, fs in os.walk(ROOT):
    ds[:] = [d for d in ds if d not in {".git", ".gradle", "build"}]
    for d in ds: dirs.append(str(Path(base)/d))
    for name in fs:
        p=Path(base)/name
        try:
            st=p.stat()
            row={"path":str(p),"size":st.st_size,"sha256":sha(p)}
            try: row["file_type"]=subprocess.run(["file","-b",str(p)],capture_output=True,text=True,timeout=15).stdout.strip()
            except Exception as e: row["file_type"]="unknown: "+str(e)
            manifest.append(row)
            low=name.lower()
            if low.endswith((".plist",".json",".xcconfig",".xml",".strings",".entitlements",".yaml",".yml",".toml",".ini",".cfg",".md",".txt",".swift",".m",".mm",".h",".hpp",".cpp",".c",".py")):
                try:
                    raw=p.read_bytes()
                    if low.endswith(".plist"):
                        obj=plistlib.loads(raw)
                        configs.append({"path":str(p),"format":"plist","data":redact(obj)})
                    elif low.endswith(".json"):
                        configs.append({"path":str(p),"format":"json","data":redact(json.loads(raw.decode("utf-8-sig")))})
                    else:
                        txt=raw.decode("utf-8", "replace")
                        lines=[{"line":i+1,"text":redact_text(line)[:700]} for i,line in enumerate(txt.splitlines()) if KEY.search(line) or URL.search(line)]
                        if lines: configs.append({"path":str(p),"format":"text","matches":lines[:500]})
                except Exception as e: errors.append(f"{p}: parse/read: {e}")
        except Exception as e: errors.append(f"{p}: {e}")

# Inspect every Mach-O executable/library found in the app bundle, plus any other Mach-O in repo.
for row in manifest:
    p=Path(row["path"])
    desc=row.get("file_type","")
    if "Mach-O" not in desc and p.name not in ("BrBase","blackrussia-client","update-manager"): continue
    if APP not in p.parents and p != APP: continue
    item={"path":str(p),"size":p.stat().st_size,"file":desc}
    vals=set()
    for cmd,key in [(["otool","-L",str(p)],"dependencies"),(["nm","-gU",str(p)],"exports")]:
        try:
            r=subprocess.run(cmd,capture_output=True,text=True,timeout=180)
            item[key]=r.stdout[:1500000]
            if r.returncode: item[key+"_error"]=redact_text(r.stderr[:3000])
        except Exception as e: item[key+"_error"]=str(e)
    # Never publish raw binary strings: retain only filtered, redacted indicators.
    try:
        r=subprocess.run(["strings","-a",str(p)],capture_output=True,text=True,timeout=180)
        string_lines=r.stdout.splitlines()
        for line in string_lines:
            if URL.search(line):
                for u in URL.findall(line): vals.add(safe_url(u))
            elif KEY.search(line) and HOST.search(line):
                vals.add(redact_text(line)[:350])
        item["string_line_count_scanned"]=len(string_lines)
    except Exception as e:
        item["strings_error"]=str(e)
    item["endpoint_candidates"]=sorted(vals)
    binaries.append(item)

for b in binaries:
    for hit in b["endpoint_candidates"]:
        endpoint_hits.append({"binary":b["path"],"candidate":hit})

summary={
 "repository_file_count":len(manifest),"repository_directory_count":len(dirs),
 "app_bundle_exists":APP.is_dir(),"app_bundle_file_count":sum(1 for x in manifest if str(x["path"]).startswith(str(APP)+"/")),
 "macho_count":len(binaries),"config_files_parsed_or_matched":len(configs),
 "errors":errors,"endpoint_candidate_count":len(endpoint_hits)
}
(OUT/"file-manifest.json").write_text(json.dumps({"summary":summary,"directories":sorted(dirs),"files":manifest},indent=2,ensure_ascii=False))
(OUT/"config-analysis.json").write_text(json.dumps(configs,indent=2,ensure_ascii=False))
(OUT/"macho-analysis.json").write_text(json.dumps(binaries,indent=2,ensure_ascii=False))
(OUT/"endpoint-candidates.json").write_text(json.dumps(endpoint_hits,indent=2,ensure_ascii=False))
lines=["# Full Black Russia repository audit","",f"- Files: {len(manifest)}",f"- Directories: {len(dirs)}",f"- App bundle files: {summary['app_bundle_file_count']}",f"- Mach-O binaries/libraries inspected: {len(binaries)}",f"- Config/text files parsed or matched: {len(configs)}",f"- Endpoint candidates: {len(endpoint_hits)}",f"- Errors: {len(errors)}","","## App bundle Mach-O files"]
lines += [f"- {b['path']} ({b['size']} bytes)" for b in binaries]
lines += ["","## Endpoint candidates"] + [f"- {x['binary']}: {x['candidate']}" for x in endpoint_hits]
lines += ["","## Errors"] + [f"- {x}" for x in errors]
lines += ["","## Detailed artifacts","- file-manifest.json: every tracked file and directory, size, SHA-256, file type","- config-analysis.json: parsed plist/JSON and matching config/text lines","- macho-analysis.json: dependencies, exported symbols, strings and endpoint candidates","- endpoint-candidates.json: filtered candidate list"]
(OUT/"REPORT.md").write_text("\n".join(lines)+"\n")
print((OUT/"REPORT.md").read_text())
if not APP.is_dir(): sys.exit("ERROR: expected BrBase.app not found")
