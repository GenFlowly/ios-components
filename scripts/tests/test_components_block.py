import contextlib
import io
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import components_block as cb  # noqa: E402

SOURCE = '''import SwiftUI

/// A button that shows only an icon. An icon has no text for VoiceOver to read.
///
/// A second paragraph that isn't listed.
@MainActor
public struct IconButton: View {
    /// Not a type, so not listed.
    public var body: some View { EmptyView() }
}

struct Hidden {}

/// Undocumented types are left out, and so is this comment, which sits on an internal type.
struct Internal {}

public struct Undocumented {}

public extension View {
    /// Shows `toast` at the bottom of this view, and takes it away after its duration.
    func toast(_ toast: Int) -> some View { self }
}

extension View {
    /// Internal helpers aren't listed.
    func helper() -> some View { self }
}
'''


class EntryTests(unittest.TestCase):
    def test_documented_public_types_and_modifiers_with_their_first_sentence(self):
        self.assertEqual(cb.entries(SOURCE), [
            ("IconButton", "A button that shows only an icon."),
            (".toast(…)", "Shows `toast` at the bottom of this view, and takes it away after its duration."),
        ])

    def test_a_doc_without_a_full_stop_is_taken_whole(self):
        self.assertEqual(cb.first_sentence(["No full stop here"]), "No full stop here")


class CommandTests(unittest.TestCase):
    def setUp(self):
        self.root = Path(tempfile.mkdtemp())
        for module in cb.MODULES:
            (self.root / "Sources" / module).mkdir(parents=True)
        (self.root / "Sources/ComponentKit/IconButton.swift").write_text(SOURCE)
        (self.root / "agents").mkdir()

    def run_main(self, *args):
        out, err = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            code = cb.main(list(args), root=self.root)
        return code, out.getvalue(), err.getvalue()

    def test_writes_the_block_then_checks_it(self):
        self.assertEqual(self.run_main("--check")[0], 1)
        code, out, _ = self.run_main()
        self.assertEqual(code, 0)
        self.assertIn("2 entries", out)
        text = (self.root / "agents/components.md").read_text()
        self.assertTrue(text.startswith("<!-- ios-components:components:start -->"))
        self.assertIn("### ComponentKit\n\n- `IconButton`: A button that shows only an icon.", text)
        self.assertNotIn("### GestureKit", text)
        self.assertEqual(self.run_main("--check")[0], 0)
        (self.root / "agents/components.md").write_text(text.replace("only an icon", "an icon"))
        code, _, err = self.run_main("--check")
        self.assertEqual(code, 1)
        self.assertIn("out of date", err)


if __name__ == "__main__":
    unittest.main()
