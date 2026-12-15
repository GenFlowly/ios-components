#!/usr/bin/env python3
"""Write the library's `components` block for apps' AGENTS.md from the components' doc comments.

    scripts/components_block.py           # rewrites agents/components.md
    scripts/components_block.py --check   # fails when agents/components.md is out of date (CI)

Each public type and each public View modifier with a doc comment, in ComponentKit, GestureKit and LocalizationKit,
gets one line: its name and the first sentence of its doc comment. So an agent can find a component without running
the gallery, and the list can't drift from the code.
"""
from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

MODULES = ["ComponentKit", "GestureKit", "LocalizationKit"]
DECLARATION = re.compile(r"^public (?:final )?(?:struct|enum|class|protocol) (\w+)")
MODIFIER = re.compile(r"^\s+(?:@\w+\s+)*(?:public )?func (\w+)\(")
FIRST_SENTENCE = re.compile(r"^(.+?[.!?])(?:\s|$)")

HEADER = """<!-- ios-components:components:start -->
## Components (from the component library; a library upgrade rewrites this block)

Look here before writing a view, and use a library component when one fits. When an app needs a component another app
also has, propose it for the library instead of copying it. The app's own views follow the library's rules: a label on
every control, tap targets of 44 × 44 points or more, text that grows with Dynamic Type, Reduce Motion respected, and
another way to do anything a gesture does.

Components take their text already localized, as a `String`, and so should `.navigationTitle`. Pass
`LocalizedStringResource("…", comment: "…").string(in: locale)`, with `locale` from `@Environment(\\.locale)`, so the
text follows the in-app language choice at once, on screens under the one showing too. `String(localized:)` stays in
the language the app launched in, and a `Text` title isn't redrawn on a screen that's covered.

This list is generated from the components' doc comments (`scripts/components_block.py`)."""
FOOTER = "<!-- ios-components:components:end -->"


def first_sentence(doc: list[str]) -> str:
    paragraph = " ".join(doc).split("\n\n")[0].strip()
    match = FIRST_SENTENCE.match(paragraph)
    return match.group(1) if match else paragraph


def entries(source: str) -> list[tuple[str, str]]:
    """(name, first sentence) for each documented public type, and each documented modifier in a View extension."""
    found = []
    doc: list[str] = []
    view_extension: str | None = None  # "public" or "internal" while inside an extension of View
    for line in source.splitlines():
        stripped = line.strip()
        if stripped.startswith("///"):
            text = stripped[3:].strip()
            doc.append(text if text else "\n\n")
            continue
        extension = re.match(r"^(public )?extension View\b", line)
        if extension:
            view_extension = "public" if extension.group(1) else "internal"
        elif line.startswith("}"):
            view_extension = None
        declaration = DECLARATION.match(line)
        modifier = MODIFIER.match(line) if view_extension else None
        if doc and declaration:
            found.append((declaration.group(1), first_sentence(doc)))
        elif doc and modifier and (view_extension == "public" or line.lstrip().startswith("public")):
            found.append((f".{modifier.group(1)}(…)", first_sentence(doc)))
        if not stripped.startswith("@"):
            doc = []
    return found


def block(root: Path) -> str:
    lines = [HEADER]
    for module in MODULES:
        items = []
        for file in sorted((root / "Sources" / module).glob("*.swift")):
            items += entries(file.read_text(encoding="utf-8"))
        if items:
            lines += ["", f"### {module}", ""]
            lines += [f"- `{name}`: {sentence}" for name, sentence in items]
    return "\n".join(lines + [FOOTER]) + "\n"


def main(argv: list[str] | None = None, root: Path | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--check", action="store_true", help="fail when agents/components.md is out of date")
    args = parser.parse_args(argv)
    root = root or Path(__file__).resolve().parent.parent
    target = root / "agents" / "components.md"
    expected = block(root)
    if args.check:
        current = target.read_text(encoding="utf-8") if target.exists() else ""
        if current != expected:
            print("agents/components.md is out of date: run scripts/components_block.py and commit it", file=sys.stderr)
            return 1
        print(f"agents/components.md is up to date ({expected.count(chr(10) + '- ')} entries)")
        return 0
    target.write_text(expected, encoding="utf-8")
    print(f"Wrote agents/components.md ({expected.count(chr(10) + '- ')} entries)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
