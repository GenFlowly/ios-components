#!/usr/bin/env python3
"""Fail on any colour, font size or spacing value written into library code.

    scripts/check_values.py              # Sources/ of this package
    scripts/check_values.py Sources/X    # one folder

Colours, fonts, spacing and corner radii come from the app's theme, so library code may only name theme roles.
A number that isn't a look, such as the 44 pt minimum tap target or a gesture's commit distance, stays legal with
a comment on the same line: `// values: <why>`.
"""
from __future__ import annotations

import argparse
import re
import sys
from dataclasses import dataclass
from pathlib import Path

SYSTEM_COLOURS = "red|orange|yellow|green|mint|teal|cyan|blue|indigo|purple|pink|brown|white|gray|grey|black|primary|secondary"
RULES = [
    ("a colour", re.compile(r"\b(?:Color|UIColor|CGColor)\s*\(\s*(?:red|hue|white|displayP3|cgColor|uiColor|_colorLiteralRed|#)")),
    ("a colour", re.compile(r"#colorLiteral\b")),
    ("a colour", re.compile(r"[\"']#[0-9A-Fa-f]{6}(?:[0-9A-Fa-f]{2})?[\"']")),
    ("a colour", re.compile(r"\b0x[0-9A-Fa-f]{6}\b")),
    ("a colour", re.compile(rf"\b(?:Color|UIColor)\.(?:{SYSTEM_COLOURS})\b|\bUIColor\.system[A-Z]\w*")),
    ("a colour", re.compile(rf"\.(?:foregroundStyle|foregroundColor|background|tint|fill|stroke|accentColor|border|shadow)\(\s*\.(?:{SYSTEM_COLOURS})\b")),
    ("a font size", re.compile(r"\b(?:size|ofSize|fontSize)\s*:\s*-?\d")),
    ("a font size", re.compile(r"\.system\(\s*size\b")),
    ("a spacing value", re.compile(r"\bspacing\s*:\s*[1-9]")),
    ("a spacing value", re.compile(r"\.padding\(\s*(?:\.\w+\s*,\s*)?[1-9]")),
    ("a spacing value", re.compile(r"\.padding\(\s*EdgeInsets\(")),
    ("a corner radius", re.compile(r"\bcornerRadius\s*:\s*[1-9]")),
]
ALLOW = re.compile(r"//\s*values:\s*\S")


@dataclass(frozen=True)
class Finding:
    file: Path
    line: int
    kind: str
    text: str

    def __str__(self) -> str:
        return f"{self.file}:{self.line}: {self.kind} in library code: {self.text.strip()}. Use a theme role, or add `// values: <why>` if it isn't a look."


def strip_comment(line: str) -> str:
    in_string = False
    for index, char in enumerate(line):
        if char == '"' and (index == 0 or line[index - 1] != "\\"):
            in_string = not in_string
        if not in_string and line.startswith("//", index):
            return line[:index]
    return line


def scan(source: str, file: Path) -> list[Finding]:
    findings = []
    for number, line in enumerate(source.splitlines(), 1):
        if ALLOW.search(line):
            continue
        code = strip_comment(line)
        for kind, pattern in RULES:
            if pattern.search(code):
                findings.append(Finding(file, number, kind, line))
                break
    return findings


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("paths", nargs="*", type=Path, default=[Path("Sources")])
    args = parser.parse_args(argv)

    files = sorted(file for path in args.paths for file in ([path] if path.is_file() else path.rglob("*.swift")))
    findings = [finding for file in files for finding in scan(file.read_text(encoding="utf-8"), file)]
    for finding in findings:
        print(finding, file=sys.stderr)
    if findings:
        return 1
    print(f"Values OK: {len(files)} files use theme roles only")
    return 0


if __name__ == "__main__":
    sys.exit(main())
