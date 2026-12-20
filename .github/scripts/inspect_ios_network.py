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


# ARM64 cross-reference pass: list BL call-sites that target exported RakNet
# Connect functions. This is static evidence only; it does not rewrite the binary.
try:
    import lief
    from capstone import Cs, CS_ARCH_ARM64, CS_MODE_ARM
    from capstone.arm64 import ARM64_INS_BL
except ImportError:
    report.append("## ARM64 call-site tracing unavailable (install lief + capstone)")
else:
    for path in TARGETS:
        if not path.is_file():
            continue
        try:
            binary = lief.parse(str(path))
            if binary is None:
                report.append(f"## Could not parse Mach-O: {path}")
                continue
            symbols = list(binary.symbols)
            targets = {}
            for sym in symbols:
                name = getattr(sym, "name", "")
                if name and ("RakPeer::Connect" in name or "RakClient::Connect" in name):
                    targets[int(sym.value)] = name
            if not targets:
                report.append(f"## No exported Connect symbol addresses in {path}")
                continue
            md = Cs(CS_ARCH_ARM64, CS_MODE_ARM)
            hits = []
            for section in binary.sections:
                try:
                    data = bytes(section.content)
                    base = int(section.virtual_address)
                except Exception:
                    continue
                if not data or "text" not in section.name.lower():
                    continue
                for insn in md.disasm(data, base):
                    if insn.id == ARM64_INS_BL and insn.operands:
                        op = insn.operands[0]
                        if op.type == 2 and int(op.imm) in targets:
                            hits.append((insn.address, targets[int(op.imm)], insn.mnemonic, insn.op_str))
            report.append(f"## ARM64 direct BL references in {path}")
            if hits:
                for address, target, mnemonic, operands in hits:
                    report.append(f"0x{address:x} -> {target} ({mnemonic} {operands})")
            else:
                report.append("No direct BL references found; indirect calls/vtable dispatch are not covered.")
        except Exception as exc:
            report.append(f"## ARM64 tracing failed for {path}: {type(exc).__name__}: {exc}")

output = "\\n".join(report)
Path("ios-network-inspection.txt").write_text(output, encoding="utf-8")
print(output)
