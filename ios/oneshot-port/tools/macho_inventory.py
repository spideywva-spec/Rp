#!/usr/bin/env python3
"""Generate a lightweight native Black Russia iOS client symbol/string inventory."""
from pathlib import Path
import argparse
import subprocess
import re

PATTERNS = re.compile(r"(LocalPlayer|RemotePlayer|PlayerSpawn|PlayerUnspawn|PlayerWasHit|Weapon|Inventory|Health|Armor|Damage|Aim|Camera|CMapPlayers|NetworkUiEvent|PlayerSelection|GameState|Vehicle|Ped|RakNet|Samp)", re.IGNORECASE)

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("binary", type=Path, help="BrBase executable or blackrussia-client Mach-O")
    parser.add_argument("--out", type=Path, default=Path("ios/oneshot-port/reports"))
    args = parser.parse_args()
    if not args.binary.is_file():
        raise SystemExit(f"Binary not found: {args.binary}")
    args.out.mkdir(parents=True, exist_ok=True)
    info = subprocess.run(["file", str(args.binary)], capture_output=True, text=True, check=True)
    raw = subprocess.run(["strings", "-a", str(args.binary)], capture_output=True, text=True, check=True).stdout
    lines = sorted({line.strip() for line in raw.splitlines() if PATTERNS.search(line)})
    report = ["# Mach-O inventory", "", f"Target: {args.binary}", "", "## file(1)", "", info.stdout.strip(), "", "## Matched strings", ""]
    report.extend(f"- {line.replace(chr(96), '')}" for line in lines)
    report += ["", f"Matched strings: **{len(lines)}**", "", "> Matches are investigation clues, not confirmed hook addresses or runtime-safe APIs."]
    output = args.out / (args.binary.name + "-inventory.md")
    output.write_text("\\n".join(report) + "\\n", encoding="utf-8")
    print(f"Wrote {output} ({len(lines)} matched strings)")

if __name__ == "__main__":
    main()
