#!/usr/bin/env python3
"""Static network-string inventory for the extracted Black Russia iOS Mach-O files.

This does not patch or emulate the proprietary client protocol. It safely reports
network-related strings and URL paths while stripping query strings/fragments.
"""
import re
from pathlib import Path
from urllib.parse import urlsplit

ROOT = Path("extracted/com.blackhub.bronline_v1.107.0_und3fined/Payload/BrBase.app")
TARGETS = [
    ROOT / "BrBase",
    ROOT / "Frameworks/blackrussia-client.framework/blackrussia-client",
    ROOT / "Frameworks/update-manager.framework/update-manager",
]
URL_RE = re.compile(r"https?://[^\s\x00\"'<>]{4,}", re.I)
DOMAIN_RE = re.compile(r"(?i)\b(?:[a-z0-9-]+\.)+(?:com|net|org|ru|team|io|app|gg|dev|online)\b")
KEY_RE = re.compile(
    r"(?i)(https?://|wss?://|api|auth|login|token|server|endpoint|cdn|socket|"
    r"websocket|grpc|protobuf|blackhub|blackrussia|bronline|update|launcher|"
    r"gateway|session|matchmaking|connect)"
)
ASCII_RE = re.compile(rb"[\x20-\x7e]{5,}")
UTF16_RE = re.compile(rb"(?:[\x20-\x7e]\x00){5,}")

def iter_strings(data):
    for pattern, encoding in ((ASCII_RE, "ascii"), (UTF16_RE, "utf-16le")):
        for match in pattern.finditer(data):
            try:
                yield match.start(), match.group().decode(encoding, "ignore")
            except UnicodeDecodeError:
                continue

def sanitize_url(value):
    try:
        parsed = urlsplit(value)
        # Deliberately omit query and fragment to avoid exposing tokens/secrets.
        return f"{parsed.scheme}://{parsed.netloc}{parsed.path}"[:300]
    except ValueError:
        return value[:300]

report = []
for path in TARGETS:
    if not path.is_file():
        report.append(f"## MISSING: {path}")
        continue
    data = path.read_bytes()
    report.append(f"## {path} ({len(data)} bytes)")
    report.append(f"Format header: {data[:4].hex()}")

    found = set()
    for offset, value in iter_strings(data):
        if not (KEY_RE.search(value) or URL_RE.search(value) or DOMAIN_RE.search(value)):
            continue
        urls = URL_RE.findall(value)
        if urls:
            items = [sanitize_url(url) for url in urls]
        elif DOMAIN_RE.search(value):
            items = [value[:300]]
        else:
            items = [value[:240]]
        for item in items:
            found.add((offset, item))

    if not found:
        report.append("No network-related strings matched.")
    else:
        for offset, value in sorted(found):
            report.append(f"0x{offset:08x}  {value}")
    report.append("")

output = "\n".join(report)
Path("ios-network-inspection.txt").write_text(output, encoding="utf-8")
print(output)


# ARM64 call-site tracing is added in a follow-up pass when Capstone is available.
