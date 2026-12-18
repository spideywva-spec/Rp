#!/usr/bin/env python3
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
KEY_RE = re.compile(r"(?i)(https?://|wss?://|api|auth|login|token|server|endpoint|cdn|socket|websocket|grpc|protobuf|blackhub|blackrussia|bronline|update|launcher)")
def strings(data, wide=False):
    pat = rb"(?:[\x20-\x7e]\x00){4,}" if wide else rb"[\x20-\x7e]{5,}"
    for m in re.finditer(pat, data):
        raw = m.group()
        try:
            yield raw.decode("utf-16le" if wide else "ascii", "ignore")
        except Exception:
            pass

out = []
for path in TARGETS:
    if not path.exists():
        out.append(f"## MISSING: {path}")
        continue
    data = path.read_bytes()
    out.append(f"## {path} ({len(data)} bytes)")
    found = set()
    for s in list(strings(data)) + list(strings(data, True)):
        if not KEY_RE.search(s) and not URL_RE.search(s) and not DOMAIN_RE.search(s):
            continue
        # Report URL host/path only; remove query and fragment to avoid leaking embedded credentials.
        if URL_RE.search(s):
            for u in URL_RE.findall(s):
                try:
                    p = urlsplit(u)
                    safe = f"{p.scheme}://{p.netloc}{p.path}"
                    found.add(safe[:300])
                except Exception:
                    pass
        elif DOMAIN_RE.search(s):
            found.add(s[:300])
        elif KEY_RE.search(s):
            found.add(s[:240])
    out.extend(sorted(found))
    out.append("")
Path("ios-network-inspection.txt").write_text("\n".join(out), encoding="utf-8")
print("\n".join(out))
