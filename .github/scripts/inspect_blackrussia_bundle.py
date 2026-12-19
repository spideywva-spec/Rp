#!/usr/bin/env python3
"""Read-only architecture inventory for the Black Russia iOS app bundle.

Scans every Mach-O executable/library, including binaries nested in .framework
folders. It does not modify, patch, re-sign, or repack the vendor app.
"""
import hashlib
import json
import plistlib
import re
import subprocess
from pathlib import Path

ROOT = Path("extracted/com.blackhub.bronline_v1.107.0_und3fined")
APP = ROOT / "Payload/BrBase.app"
OUT = Path("build/ios-reconstruction")
OUT.mkdir(parents=True, exist_ok=True)

def run(args, timeout=120):
    try:
        p = subprocess.run(args, text=True, stdout=subprocess.PIPE,
                           stderr=subprocess.STDOUT, timeout=timeout)
        return p.stdout.strip()
    except Exception as exc:
        return f"[{type(exc).__name__}: {exc}]"

if not APP.is_dir():
    raise SystemExit(f"Missing expected app bundle: {APP}")
info = plistlib.loads((APP / "Info.plist").read_bytes())
report = {
    "bundle": {k: info.get(k) for k in (
        "CFBundleIdentifier", "CFBundleName", "CFBundleShortVersionString",
        "CFBundleVersion", "MinimumOSVersion", "CFBundleExecutable",
        "UIDeviceFamily", "UIRequiredDeviceCapabilities")},
    "file_count": 0,
    "total_bytes": 0,
    "frameworks": [],
    "mach_o": [],
    "non_macho_executables": [],
    "limitations": [
        "The IPA contains compiled Mach-O binaries, not the original source project.",
        "Symbols and dependency metadata can identify interfaces and libraries but cannot restore original source code.",
        "This report does not establish protocol compatibility with any game server.",
        "A functional clean-room client requires original source or a separately implemented client and authorized server protocol."
    ]
}

for path in sorted(APP.rglob("*")):
    if not path.is_file():
        if path.suffix == ".framework":
            report["frameworks"].append(str(path.relative_to(APP)))
        continue
    size = path.stat().st_size
    report["file_count"] += 1
    report["total_bytes"] += size
    desc = run(["/usr/bin/file", "-b", str(path)], timeout=20)
    if "Mach-O" not in desc:
        continue

    rel = str(path.relative_to(APP))
    item = {
        "path": rel,
        "size": size,
        "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
        "file_type": desc,
        "architectures": run(["/usr/bin/lipo", "-info", str(path)], timeout=30),
        "linked_libraries": run(["/usr/bin/otool", "-L", str(path)], timeout=45),
    }
    exports = run(["/usr/bin/nm", "-gU", str(path)], timeout=90)
    export_lines = [line.strip() for line in exports.splitlines() if line.strip()]
    item["exported_symbol_count"] = len(export_lines)
    item["exported_symbols_sample"] = export_lines[:250]

    # Read-only string scan: surface potential engine/gameplay interfaces for
    # manual reverse-engineering review; matches are clues, never ABI proof.
    strings = run(["/usr/bin/strings", "-a", str(path)], timeout=120)
    candidates = [line.strip() for line in strings.splitlines()
                  if len(line.strip()) >= 4 and
                  re.search(r"(player|ped|entity|actor|camera|render|world.?to.?screen|"
                            r"matrix|vehicle|health|armor|weapon|game.?loop|"
                            r"update|draw|scene|samp|raknet|black.?russia)", line,
                            re.IGNORECASE)]
    item["candidate_runtime_strings_count"] = len(candidates)
    item["candidate_runtime_strings"] = candidates[:1500]
    report["mach_o"].append(item)

report["mach_o"].sort(key=lambda x: x["size"], reverse=True)
(OUT / "inventory.json").write_text(
    json.dumps(report, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
)

lines = [
    "# Black Russia iOS binary architecture inventory", "",
    f"- Bundle ID: {report['bundle'].get('CFBundleIdentifier')}",
    f"- Version: {report['bundle'].get('CFBundleShortVersionString')} ({report['bundle'].get('CFBundleVersion')})",
    f"- Minimum iOS: {report['bundle'].get('MinimumOSVersion')}",
    f"- Files: {report['file_count']}",
    f"- Total bundle size: {report['total_bytes']:,} bytes",
    f"- Framework folders: {len(report['frameworks'])}",
    f"- Mach-O binaries/libraries inspected: {len(report['mach_o'])}", "",
    "## Mach-O inventory", "",
    "## Runtime string leads (heuristic; not validated interfaces)",
    "Strings can be references, debug text, or unrelated data. Do not use them as offsets or call signatures.", ""
]
for binary in report["mach_o"]:
    lines += [
        f"### {binary['path']}",
        f"- Size: {binary['size']:,} bytes",
        f"- Format: {binary['file_type']}",
        f"- Architectures: {binary['architectures']}",
        f"- Exported symbols: {binary['exported_symbol_count']}",
        "- Linked libraries:",
        *[f"  - {line}" for line in binary["linked_libraries"].splitlines()[1:]],
        f"- Candidate runtime strings: {binary.get('candidate_runtime_strings_count', 0)}",
        *[f"  - `{line}`" for line in binary.get("candidate_runtime_strings", [])[:80]],
        ""
    ]
lines += ["## Framework directories", *[f"- {x}" for x in report["frameworks"]], "",
          "## Limits", *[f"- {x}" for x in report["limitations"]]]
(OUT / "REPORT.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
print((OUT / "REPORT.md").read_text(encoding="utf-8"))
