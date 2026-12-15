#!/usr/bin/env python3
"""Prove that misuse of the library's API doesn't compile.

    scripts/check_compile_fails.py

Each file in compile-fail/<Module>/ is a small client of that module, starting with `// expect: <part of the error>`.
The script builds the module (and the modules it depends on) for the iOS simulator, typechecks the client against
it, and fails when the client compiles, or fails with a different error.
"""
from __future__ import annotations

import argparse
import json
import subprocess
import sys
import tempfile
from dataclasses import dataclass
from pathlib import Path

TARGET = "arm64-apple-ios18.0-simulator"
# SwiftPM generates `Bundle.module` for a target with resources; swiftc alone doesn't, so typechecking gets a stand-in.
BUNDLE_ACCESSOR = """import Foundation

extension Foundation.Bundle {
    static let module = Bundle.main
}
"""


@dataclass(frozen=True)
class Case:
    module: str
    file: Path
    expected: str


def cases_in(folder: Path) -> list[Case]:
    cases = []
    for file in sorted(folder.glob("*/*.swift")):
        first = file.read_text(encoding="utf-8").splitlines()[0] if file.stat().st_size else ""
        if not first.startswith("// expect:") or not first.removeprefix("// expect:").strip():
            raise ValueError(f"{file} must start with `// expect: <part of the error>`")
        cases.append(Case(file.parent.name, file, first.removeprefix("// expect:").strip()))
    return cases


def dependency_order(package: dict, module: str) -> list[str]:
    targets = {t["name"]: t for t in package["targets"]}
    order: list[str] = []

    def visit(name: str) -> None:
        if name in order:
            return
        for dependency in targets[name].get("dependencies", []):
            for kind in ("byName", "target"):
                if kind in dependency and dependency[kind][0] in targets:
                    visit(dependency[kind][0])
        order.append(name)

    visit(module)
    return order


def run(command: list[str], cwd: Path | None = None) -> subprocess.CompletedProcess:
    return subprocess.run(command, capture_output=True, text=True, cwd=cwd)


def swiftc(sdk: str, *arguments: str) -> list[str]:
    return ["xcrun", "swiftc", "-sdk", sdk, "-target", TARGET, "-swift-version", "6", *arguments]


def module_sources(package: dict, module: str, root: Path, build: Path) -> list[str]:
    sources = sorted(str(p) for p in (root / "Sources" / module).rglob("*.swift"))
    target = next((t for t in package["targets"] if t["name"] == module), {})
    if target.get("resources"):
        accessor = build / f"{module}_resource_bundle_accessor.swift"
        accessor.write_text(BUNDLE_ACCESSOR, encoding="utf-8")
        sources.append(str(accessor))
    return sources


def check(case: Case, package: dict, root: Path, sdk: str, build: Path) -> str | None:
    for module in dependency_order(package, case.module):
        sources = module_sources(package, module, root, build)
        built = run(swiftc(sdk, "-parse-as-library", "-emit-module", "-module-name", module,
                           "-emit-module-path", str(build / f"{module}.swiftmodule"), "-I", str(build), *sources))
        if built.returncode != 0:
            return f"{module} didn't build: {built.stderr.strip()}"
    result = run(swiftc(sdk, "-typecheck", "-I", str(build), str(case.file)))
    if result.returncode == 0:
        return f"{case.file} compiled, but must fail with: {case.expected}"
    if case.expected not in result.stderr:
        return f"{case.file} failed with a different error than `{case.expected}`:\n{result.stderr.strip()}"
    return None


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--root", type=Path, default=Path.cwd())
    args = parser.parse_args(argv)

    root = args.root.resolve()
    cases = cases_in(root / "compile-fail")
    package = json.loads(run(["swift", "package", "dump-package"], cwd=root).stdout) if cases else {"targets": []}
    sdk = run(["xcrun", "--sdk", "iphonesimulator", "--show-sdk-path"]).stdout.strip()
    failures = []
    with tempfile.TemporaryDirectory() as build:
        for case in cases:
            problem = check(case, package, root, sdk, Path(build))
            if problem:
                failures.append(problem)
            else:
                print(f"Doesn't compile, as it shouldn't: {case.file.relative_to(root)}")
    for failure in failures:
        print(failure, file=sys.stderr)
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
