#!/usr/bin/env python3
"""Inspect extracted Black Russia iOS app bundle; never modifies or repacks it."""
import json, os, plistlib, subprocess, hashlib
from pathlib import Path

ROOT = Path("extracted/com.blackhub.bronline_v1.107.0_und3fined")
APP = ROOT / "Payload/BrBase.app"
OUT = Path("build/ios-reconstruction")
OUT.mkdir(parents=True, exist_ok=True)
report = {"bundle_path": str(APP), "files": [], "executables": [], "frameworks": [], "strings_hits": [], "limitations": []}

def run(args):
    try:
        return subprocess.run(args, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=90).stdout
    except Exception as e:
        return f"[command error] {e}"

if not APP.exists():
    raise SystemExit(f"Missing expected extracted app: {APP}")
plist = plistlib.loads((APP / "Info.plist").read_bytes())
report["bundle"] = {k: plist.get(k) for k in ("CFBundleIdentifier","CFBundleName","CFBundleShortVersionString","MinimumOSVersion","CFBundleExecutable","UIDeviceFamily")}
for p in APP.rglob("*"):
    if not p.is_file(): continue
    rel = str(p.relative_to(APP))
    size = p.stat().st_size
    report["files"].append({"path":rel,"size":size})
    if p.name.endswith(".framework"):
        report["frameworks"].append(rel)
    if p.name in (plist.get("CFBundleExecutable"),) or p.suffix in (".dylib",):
        report["executables"].append({"path":rel,"size":size,"sha256":hashlib.sha256(p.read_bytes()).hexdigest()})
        report["macho_"+p.name] = run(["file",str(p)])
        report["deps_"+p.name] = run(["otool","-L",str(p)])
        report["symbols_"+p.name] = run(["nm","-gU",str(p)])[:250000]
        strings = run(["strings","-a",str(p)])
        needles = ("blackrussia","raknet","samp","crmp","server","login","oauth","api.blackrussia","socket","rpc")
        hits = [line.strip() for line in strings.splitlines() if any(n in line.lower() for n in needles)]
        report["strings_hits"].extend({"binary":rel,"hit":h[:500]} for h in hits[:4000])
report["file_count"] = len(report["files"])
report["total_bytes"] = sum(x["size"] for x in report["files"])
report["limitations"] = [
 "This is a precompiled app bundle, not original Xcode/source files.",
 "Mach-O metadata, exported symbols and strings are inspection evidence, not reconstructed original source.",
 "Game-server compatibility cannot be inferred from a TCP reachability probe or endpoint config alone.",
 "Do not patch/re-sign/rebuild the vendor binary as though it were source; a real source project requires original source or a separately reimplemented client."
]
(OUT/"inventory.json").write_text(json.dumps(report,indent=2,ensure_ascii=False))
md = ["# Black Russia iOS binary inspection", "", f"- Bundle ID: {report['bundle'].get('CFBundleIdentifier')}", f"- Version: {report['bundle'].get('CFBundleShortVersionString')}", f"- Minimum iOS: {report['bundle'].get('MinimumOSVersion')}", f"- Files: {report['file_count']}", f"- Total bundle bytes: {report['total_bytes']}", "", "## Large/executable files"]
md += [f"- {x['path']} — {x['size']} bytes — SHA256 {x['sha256']}" for x in report["executables"]]
md += ["", "## Framework folders"] + [f"- {x}" for x in report["frameworks"]]
md += ["", "## Binary dependency and symbol details", "See inventory.json for file(1), otool -L and nm output plus filtered strings.", "", "## Reality check"] + [f"- {x}" for x in report["limitations"]]
(OUT/"REPORT.md").write_text("\n".join(md)+"\n")
print((OUT/"REPORT.md").read_text())
