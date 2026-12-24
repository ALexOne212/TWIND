"""Checks that every tr('...') literal has an English entry in en_strings.dart.

Usage (from any directory, Python 3.9+):
    python tools/check_l10n.py

Exit code 0 when there are no missing keys, 1 otherwise.
The script lives in the repository so the check works on any machine, not only
where the temporary `missing.py` helper was created.
"""
from __future__ import annotations

import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'lib')
EN = os.path.join(ROOT, 'core', 'l10n', 'en_strings.dart')


def unescape(s: str) -> str:
    out = []
    i = 0
    while i < len(s):
        c = s[i]
        if c == '\\' and i + 1 < len(s):
            n = s[i + 1]
            if n == 'n':
                out.append('\n')
            elif n == 't':
                out.append('\t')
            elif n == "'":
                out.append("'")
            elif n == '"':
                out.append('"')
            elif n == '\\':
                out.append('\\')
            elif n == '$':
                out.append('$')
            else:
                out.append(n)
            i += 2
        else:
            out.append(c)
            i += 1
    return ''.join(out)


def main() -> int:
    with open(EN, encoding='utf-8') as f:
        en_text = f.read()

    keys = set()
    for m in re.finditer(r"^\s*'((?:[^'\\]|\\.)*)'\s*:", en_text, re.M):
        keys.add(unescape(m.group(1)))

    pat = re.compile(r"tr\(\s*'((?:[^'\\]|\\.)*)'")
    found: dict[str, set[str]] = {}
    for dirpath, _, files in os.walk(ROOT):
        for f in files:
            if not f.endswith('.dart'):
                continue
            p = os.path.join(dirpath, f)
            if os.path.abspath(p) == os.path.abspath(EN):
                continue
            with open(p, encoding='utf-8') as src_file:
                src = src_file.read()
            for m in pat.finditer(src):
                s = unescape(m.group(1))
                found.setdefault(s, set()).add(os.path.relpath(p, ROOT))

    missing = sorted(set(found) - keys)
    print('keys', len(keys), 'literals', len(found), 'missing', len(missing))
    for s in missing:
        print(repr(s), '::', ', '.join(sorted(found[s])))
    return 1 if missing else 0


if __name__ == '__main__':
    sys.exit(main())
