#!/usr/bin/env python3
import json
import socket
from pathlib import Path

cfg = json.loads(Path("blackrussia-ios-v2/server-profile.json").read_text())
host, port = cfg["host"], int(cfg["port"])
print(f"Configured endpoint: {host}:{port} ({cfg.get('transport', 'tcp')})")
try:
    with socket.create_connection((host, port), timeout=8):
        print("TCP reachability: connected")
except OSError as exc:
    print(f"TCP reachability: failed ({exc})")
    raise SystemExit(1)
print("Note: TCP reachability does not verify the Black Russia protocol or successful game login.")
