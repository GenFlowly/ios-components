import contextlib
import io
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import check_values as cv  # noqa: E402

FILE = Path("Sources/X/X.swift")


def kinds(source):
    return [finding.kind for finding in cv.scan(source, FILE)]


class ColourTests(unittest.TestCase):
    def test_colour_initialisers_fail(self):
        for line in [
            "let c = Color(red: 0.1, green: 0.2, blue: 0.3)",
            "let c = UIColor(white: 0.5, alpha: 1)",
            "let c = Color(hue: 0.5, saturation: 1, brightness: 1)",
            "let c = Color(uiColor: .systemBlue)",
            "let c = #colorLiteral(red: 1, green: 0, blue: 0, alpha: 1)",
            'let hex = "#1A73E8"',
            'let hex = "#1A73E8FF"',
            "let hex = 0x1A73E8",
        ]:
            with self.subTest(line=line):
                self.assertEqual(kinds(line), ["a colour"])

    def test_system_colours_fail(self):
        for line in ["Text(title).foregroundStyle(.blue)", "let c = Color.red", "view.background(.black)", "let c = UIColor.systemRed", ".tint(.secondary)"]:
            with self.subTest(line=line):
                self.assertEqual(kinds(line), ["a colour"])

    def test_theme_roles_and_clear_pass(self):
        for line in [
            "Text(title).foregroundStyle(theme.colors.textPrimary)",
            "view.background(.clear)",
            "let c = theme.colors.primary",
            "let c = Color(\"brandBlue\")",
            "let colour = Color(self.role)",
        ]:
            with self.subTest(line=line):
                self.assertEqual(kinds(line), [])


class SizeTests(unittest.TestCase):
    def test_font_sizes_fail(self):
        for line in [".font(.system(size: 17))", "UIFont.systemFont(ofSize: 12)", "Font.custom(\"Roboto\", size: 14)", ".font(.system(size: theme.size))"]:
            with self.subTest(line=line):
                self.assertEqual(kinds(line), ["a font size"])

    def test_spacing_and_radii_fail(self):
        for line, kind in [
            ("VStack(spacing: 8) {", "a spacing value"),
            (".padding(16)", "a spacing value"),
            (".padding(.horizontal, 12)", "a spacing value"),
            (".padding(EdgeInsets(top: 1, leading: 2, bottom: 3, trailing: 4))", "a spacing value"),
            ("RoundedRectangle(cornerRadius: 12)", "a corner radius"),
        ]:
            with self.subTest(line=line):
                self.assertEqual(kinds(line), [kind])

    def test_theme_values_and_zero_pass(self):
        for line in [
            "VStack(spacing: theme.spacing.m) {",
            "VStack(spacing: 0) {",
            ".padding(theme.spacing.s)",
            ".padding(.horizontal, theme.spacing.l)",
            "RoundedRectangle(cornerRadius: theme.radii.m)",
            ".font(theme.fonts.body)",
        ]:
            with self.subTest(line=line):
                self.assertEqual(kinds(line), [])


class AllowAndCommentTests(unittest.TestCase):
    def test_a_values_comment_allows_a_number_that_isnt_a_look(self):
        self.assertEqual(kinds(".frame(minWidth: 44, minHeight: 44).padding(4) // values: the minimum tap target"), [])

    def test_a_value_inside_a_comment_is_ignored(self):
        self.assertEqual(kinds("let x = 1 // the old code used .padding(16)"), [])
        self.assertEqual(kinds("// Color(red: 1, green: 0, blue: 0)"), [])

    def test_slashes_inside_a_string_are_not_a_comment(self):
        self.assertEqual(kinds('let url = "https://x.y"; view.padding(8)'), ["a spacing value"])

    def test_an_empty_values_comment_does_not_allow(self):
        self.assertEqual(kinds(".padding(8) // values:"), ["a spacing value"])

    def test_one_finding_per_line(self):
        self.assertEqual(kinds(".padding(8).foregroundStyle(.red)"), ["a colour"])

    def test_the_message_names_file_line_and_fix(self):
        finding = cv.scan("\n.padding(8)", FILE)[0]
        message = str(finding)
        self.assertIn("Sources/X/X.swift:2", message)
        self.assertIn("a spacing value", message)
        self.assertIn("theme role", message)


class MainTests(unittest.TestCase):
    def setUp(self):
        self.root = Path(tempfile.mkdtemp())
        (self.root / "Sources/A").mkdir(parents=True)
        (self.root / "Sources/A/A.swift").write_text("let x = theme.colors.primary\n", encoding="utf-8")

    def run_main(self, *paths):
        out, err = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            code = cv.main([str(p) for p in paths])
        return code, out.getvalue(), err.getvalue()

    def test_clean_sources_pass(self):
        code, out, _ = self.run_main(self.root / "Sources")
        self.assertEqual(code, 0)
        self.assertIn("Values OK: 1 files", out)

    def test_a_hex_colour_fails(self):
        (self.root / "Sources/A/B.swift").write_text('let c = "#FF0000"\n', encoding="utf-8")
        code, _, err = self.run_main(self.root / "Sources")
        self.assertEqual(code, 1)
        self.assertIn("B.swift:1: a colour", err)

    def test_a_single_file_can_be_checked(self):
        code, _, _ = self.run_main(self.root / "Sources/A/A.swift")
        self.assertEqual(code, 0)


if __name__ == "__main__":
    unittest.main()
