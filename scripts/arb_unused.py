#!/usr/bin/env python3
"""List (or with --remove, delete) ARB keys of app_it.arb never referenced under lib/.

A key counts as used if it appears as a bare word in any lib/**/*.dart file
other than the generated lib/l10n/app_localizations*.dart. Run from repo root.
"""
import json, re, sys
from pathlib import Path

L10N = Path("lib/l10n")
LANGS = ["it", "en", "de", "es", "fr", "pt"]


def unused_keys():
    keys = [k for k in json.loads((L10N / "app_it.arb").read_text("utf-8")) if not k.startswith("@")]
    src = "\n".join(
        p.read_text("utf-8")
        for p in Path("lib").rglob("*.dart")
        if not p.name.startswith("app_localizations")
    )
    words = set(re.findall(r"[A-Za-z_]\w*", src))
    return [k for k in keys if k not in words]


def remove(keys):
    ks = set(keys)
    for lang in LANGS:
        p = L10N / f"app_{lang}.arb"
        lines = p.read_text("utf-8").splitlines(keepends=True)
        out, skip = [], False
        for ln in lines:
            if skip:  # inside a multi-line @key block
                skip = not ln.startswith("  }")
                continue
            m = re.match(r'  "@?([^"]+)":', ln)
            if m and m.group(1) in ks:
                skip = ln.rstrip().endswith("{")
                continue
            out.append(ln)
        text = "".join(out)
        text = re.sub(r",(\s*\n\})", r"\1", text)  # last entry may have lost its successor
        json.loads(text)
        p.write_text(text, "utf-8")


if __name__ == "__main__":
    u = unused_keys()
    if "--remove" in sys.argv:
        remove(u)
    print("\n".join(u))
    print(len(u), "unused", file=sys.stderr)
