import subprocess
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[3]

CASES = {
    "manual_font": ('let a = Text("a").font(.body)', 'let a = Text("a").textRole(.body)'),
    "literal_colour": ('let a = Color(hex: "#000000")', "let a = Color.clear"),
    "manual_button_style": ("let a = view.buttonStyle(.plain)", "let a = view.chipButton()"),
}


# Spellings that once slipped past a rule.
MORE_BAD = {
    "manual_font": ("let a = Font.body", 'let a = Image(systemName: "star")'),
    "literal_colour": (
        'let a = Text("a").foregroundStyle(on ? .red : .blue)',
        "let a = view.shadow(color: .black.opacity(0.4), radius: 1)",
    ),
}


class StyleRuleTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        found = subprocess.run(
            ["mise", "which", "swiftlint"], cwd=REPO, capture_output=True, text=True, check=True
        )
        cls.swiftlint = found.stdout.strip()

    def lint(self, folder, line):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            (root / ".swiftlint.yml").write_text((REPO / ".swiftlint.yml").read_text())
            source = root / "Sources" / "App" / folder / "Sample.swift"
            source.parent.mkdir(parents=True)
            source.write_text(line + "\n")
            done = subprocess.run(
                [self.swiftlint, "lint", "--quiet"], cwd=root, capture_output=True, text=True
            )
            return done.stdout + done.stderr

    def test_each_rule_fires_on_a_screen(self):
        for rule, (bad, good) in CASES.items():
            with self.subTest(rule=rule):
                self.assertIn(rule, self.lint("Screen", bad))
                self.assertNotIn(rule, self.lint("Screen", good))

    def test_rules_catch_the_other_spellings(self):
        for rule, lines in MORE_BAD.items():
            for bad in lines:
                with self.subTest(line=bad):
                    self.assertIn(rule, self.lint("Screen", bad))

    def test_theme_and_controls_may_style_by_hand(self):
        for rule, (bad, _) in CASES.items():
            for folder in ("Theme", "Controls"):
                with self.subTest(rule=rule, folder=folder):
                    self.assertNotIn(rule, self.lint(folder, bad))
