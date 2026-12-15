import contextlib
import io
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import check_compile_fails as ccf  # noqa: E402

PACKAGE = {"targets": [
    {"name": "Design", "dependencies": []},
    {"name": "Words", "dependencies": []},
    {"name": "Parts", "dependencies": [{"byName": ["Design", None]}, {"target": ["Words", None]}, {"product": ["Sentry", "sentry"]}]},
]}


def completed(code=0, stdout="", stderr=""):
    return subprocess.CompletedProcess([], code, stdout, stderr)


class CaseTests(unittest.TestCase):
    def setUp(self):
        self.root = Path(tempfile.mkdtemp())
        (self.root / "compile-fail/Design").mkdir(parents=True)

    def test_reads_the_expected_error_from_the_first_line(self):
        (self.root / "compile-fail/Design/A.swift").write_text("// expect: missing argument\nlet x = 1\n")
        [case] = ccf.cases_in(self.root / "compile-fail")
        self.assertEqual((case.module, case.expected), ("Design", "missing argument"))

    def test_a_case_without_an_expectation_is_an_error(self):
        (self.root / "compile-fail/Design/A.swift").write_text("let x = 1\n")
        with self.assertRaises(ValueError):
            ccf.cases_in(self.root / "compile-fail")

    def test_an_empty_expectation_or_file_is_an_error(self):
        (self.root / "compile-fail/Design/A.swift").write_text("// expect:   \n")
        with self.assertRaises(ValueError):
            ccf.cases_in(self.root / "compile-fail")
        (self.root / "compile-fail/Design/A.swift").write_text("")
        with self.assertRaises(ValueError):
            ccf.cases_in(self.root / "compile-fail")


class OrderTests(unittest.TestCase):
    def test_dependencies_build_first_and_once(self):
        self.assertEqual(ccf.dependency_order(PACKAGE, "Parts"), ["Design", "Words", "Parts"])
        self.assertEqual(ccf.dependency_order(PACKAGE, "Design"), ["Design"])


class CheckTests(unittest.TestCase):
    def setUp(self):
        self.root = Path(tempfile.mkdtemp())
        (self.root / "Sources/Design").mkdir(parents=True)
        (self.root / "Sources/Design/D.swift").write_text("public struct D {}\n")
        self.case = ccf.Case("Design", self.root / "client.swift", "missing argument")

    def run_check(self, *results):
        with mock.patch.object(ccf, "run", side_effect=list(results)) as run:
            problem = ccf.check(self.case, PACKAGE, self.root, "/sdk", Path("/build"))
        return problem, run

    def test_passes_when_the_client_fails_with_the_expected_error(self):
        problem, run = self.run_check(completed(), completed(1, stderr="error: missing argument for parameter"))
        self.assertIsNone(problem)
        self.assertIn("-emit-module", run.call_args_list[0].args[0])
        self.assertIn("-typecheck", run.call_args_list[1].args[0])

    def test_fails_when_the_client_compiles(self):
        problem, _ = self.run_check(completed(), completed(0))
        self.assertIn("compiled, but must fail with: missing argument", problem)

    def test_fails_on_a_different_error(self):
        problem, _ = self.run_check(completed(), completed(1, stderr="error: cannot find 'x'"))
        self.assertIn("different error", problem)
        self.assertIn("cannot find 'x'", problem)

    def test_a_module_with_resources_gets_a_bundle_accessor(self):
        (self.root / "Sources/Design/Resources").mkdir()
        build = Path(tempfile.mkdtemp())
        with mock.patch.object(ccf, "run", side_effect=[completed(), completed(1, stderr="error: missing argument")]) as run:
            self.assertIsNone(ccf.check(self.case, PACKAGE, self.root, "/sdk", build))
        accessor = build / "Design_resource_bundle_accessor.swift"
        self.assertIn(str(accessor), run.call_args_list[0].args[0])
        self.assertIn("static let module = Bundle.main", accessor.read_text())

    def test_a_module_without_resources_builds_from_its_own_files(self):
        self.assertEqual(ccf.sources_of(self.root, "Design", Path("/build")), [str(self.root / "Sources/Design/D.swift")])

    def test_reports_a_module_that_does_not_build(self):
        problem, _ = self.run_check(completed(1, stderr="error: broken"))
        self.assertIn("Design didn't build: error: broken", problem)


class MainTests(unittest.TestCase):
    def setUp(self):
        self.root = Path(tempfile.mkdtemp())
        (self.root / "compile-fail/Design").mkdir(parents=True)
        (self.root / "compile-fail/Design/A.swift").write_text("// expect: boom\n")
        (self.root / "Sources/Design").mkdir(parents=True)

    def run_main(self, typecheck):
        responses = [completed(stdout=json.dumps(PACKAGE)), completed(stdout="/sdk\n"), completed(), typecheck]
        out, err = io.StringIO(), io.StringIO()
        with mock.patch.object(ccf, "run", side_effect=responses), contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            code = ccf.main(["--root", str(self.root)])
        return code, out.getvalue(), err.getvalue()

    def test_reports_each_case_that_fails_as_it_should(self):
        code, out, _ = self.run_main(completed(1, stderr="error: boom"))
        self.assertEqual(code, 0)
        self.assertIn("Doesn't compile, as it shouldn't: compile-fail/Design/A.swift", out)

    def test_fails_when_a_case_compiles(self):
        code, _, err = self.run_main(completed(0))
        self.assertEqual(code, 1)
        self.assertIn("compiled, but must fail with: boom", err)

    def test_the_real_runner_returns_output(self):
        result = ccf.run(["echo", "hi"], cwd=self.root)
        self.assertEqual(result.stdout.strip(), "hi")


if __name__ == "__main__":
    unittest.main()
