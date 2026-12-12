"""Refuse to publish files that contain private data.

Checks every text file under the repository for:
- IPv4 addresses (except loopback, 0.0.0.0, documentation ranges and version-like strings);
- API keys and tokens (common vendor prefixes, long high-entropy strings);
- e-mail addresses;
- invisible Unicode (zero-width, bidi controls, tag characters) that can hide text or watermarks;
- Discord-style IDs (17-20 digit numbers);
- Windows user-profile paths;
- every term in a LOCAL deny-list that is never committed: `.sanitize-denylist` in this folder's parent or
  `%USERPROFILE%\\.friends-sanitize-denylist`, one term per line (names, machine names, account numbers, places).

Usage: python tools/sanitize_check.py [root]   -> exit 0 clean, 1 findings (printed with file:line, value masked)
"""
from __future__ import annotations

import ipaddress
import math
import os
import re
import sys
from pathlib import Path

ROOT = Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent).resolve()
SKIP_DIRS = {".git", "node_modules", ".venv", "__pycache__"}
TEXT_EXT = {".md", ".txt", ".py", ".ps1", ".cmd", ".bat", ".json", ".yml", ".yaml", ".toml", ".cfg", ".ini", ".iss",
            ".canvas", ".base", ".html", ".js", ".ts", ".sh", ""}
ALLOWED_EMAILS = {"noreply@anthropic.com"}
PATTERNS = {
    "api-key": re.compile(r"\b(sk-[A-Za-z0-9_-]{16,}|sk-ant-[A-Za-z0-9_-]{16,}|ghp_[A-Za-z0-9]{20,}|github_pat_\w{20,}|"
                          r"xox[abprs]-[A-Za-z0-9-]{10,}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{30,}|(?:PK|AK)[A-Z0-9]{18,})\b"),
    "discord-token": re.compile(r"\b[MNO][A-Za-z\d_-]{23,25}\.[A-Za-z\d_-]{6}\.[A-Za-z\d_-]{27,}\b"),
    "email": re.compile(r"\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b"),
    "discord-id": re.compile(r"(?<![\d.])\d{17,20}(?![\d.])"),
    "user-path": re.compile(r"[A-Za-z]:[\\/]+Users[\\/]+(?!<|%|Public\b|Default\b)[^\\/\s\"'`]+", re.I),
    "secret-assign": re.compile(r"(?i)\b(password|passwd|secret|token|api_?key)\s*[:=]\s*['\"]?(?![<{$%*])[^\s'\"]{8,}"),
}
INVISIBLE = re.compile("[\u00ad\u180e\u200b-\u200f\u202a-\u202e\u2060-\u2064\u2066-\u2069\ufeff\U000e0000-\U000e007f]")
IPV4 = re.compile(r"(?<![\w.=@])(\d{1,3}(?:\.\d{1,3}){3})(?![\w.])")


def _denylist() -> list[str]:
    terms = []
    for p in (ROOT.parent / ".sanitize-denylist", Path(os.environ.get("USERPROFILE", "~")) / ".friends-sanitize-denylist"):
        try:
            terms += [t.strip() for t in p.read_text(encoding="utf-8").splitlines() if t.strip() and not t.startswith("#")]
        except OSError:
            pass
    return terms


def _entropy(s: str) -> float:
    return -sum(s.count(c) / len(s) * math.log2(s.count(c) / len(s)) for c in set(s))


def _bad_ip(s: str) -> bool:
    try:
        ip = ipaddress.ip_address(s)
    except ValueError:
        return False
    if ip.is_loopback or ip.is_unspecified or str(ip).startswith(("192.0.2.", "198.51.100.", "203.0.113.")):
        return False
    return True


def scan(root: Path = ROOT) -> list[tuple[str, int, str, str]]:
    deny = _denylist()
    found = []
    for dp, dns, fns in os.walk(root):
        dns[:] = [d for d in dns if d not in SKIP_DIRS]
        for fn in fns:
            p = Path(dp) / fn
            if p.suffix.lower() not in TEXT_EXT or p.name == ".sanitize-denylist":
                continue
            try:
                lines = p.read_text(encoding="utf-8").splitlines()
            except (OSError, UnicodeDecodeError):
                continue
            rel = p.relative_to(root).as_posix()
            for i, line in enumerate(lines, 1):
                for kind, rx in PATTERNS.items():
                    for m in rx.finditer(line):
                        v = m.group(0)
                        if kind == "email" and v.lower() in ALLOWED_EMAILS:
                            continue
                        found.append((rel, i, kind, v))
                if INVISIBLE.search(line):
                    found.append((rel, i, "invisible-unicode", "U+%04X" % ord(INVISIBLE.search(line).group(0))))
                for m in IPV4.finditer(line):
                    if _bad_ip(m.group(1)):
                        found.append((rel, i, "ip-address", m.group(1)))
                for tok in re.findall(r"[A-Za-z0-9+/_=-]{40,}", line):
                    if _entropy(tok) > 4.2 and not re.fullmatch(r"[0-9a-f]{40,64}", tok):
                        found.append((rel, i, "high-entropy", tok))
                low = line.lower()
                for t in deny:
                    if t.lower() in low:
                        found.append((rel, i, "denylist", t))
    return found


def _mask(v: str) -> str:
    return v[:3] + "*" * max(3, len(v) - 5) + v[-2:] if len(v) > 6 else "*" * len(v)


if __name__ == "__main__":
    hits = scan()
    for rel, i, kind, v in hits:
        print(f"{rel}:{i}: {kind}: {_mask(v)}")
    deny_n = len(_denylist())
    print(f"{'CLEAN' if not hits else 'FINDINGS: ' + str(len(hits))} (deny-list terms checked: {deny_n})")
    sys.exit(1 if hits else 0)
