import unittest

from test_cli import CliTestCase
from test_tools import done

PAGE = "docs/mockups/css/base.css"
CLEAN = "0 problem(s) in 33 generated page(s)\n"


class MockupTests(CliTestCase):
    def runs(self, script):
        return [argv for argv in self.exec.calls if argv[-1] == f"docs/mockups/{script}.py"]

    def reply(self, script, completed):
        self.mockup_replies[script] = completed

    def setUp(self):
        super().setUp()
        self.mockup_replies = {"build": done(), "check": done(stdout=CLEAN)}
        tools = self.exec.run

        def run(argv, cwd):
            script = argv[-1].removeprefix("docs/mockups/").removesuffix(".py")
            if argv[-1].startswith("docs/mockups/") and script in self.mockup_replies:
                self.exec.calls.append(list(argv))
                return self.mockup_replies[script]
            return tools(argv, cwd)

        self.exec.run = run

    def test_a_changed_mockup_file_runs_the_checker(self):
        self.change(PAGE, content="a{}\n")
        status, output = self.run_cli("check")
        self.assertEqual((status, output), (0, "Checks passed: 1 file checked\n"))
        self.assertEqual(len(self.runs("check")), 1)
        self.assertEqual(self.runs("build"), [])

    def test_other_changes_do_not_run_it(self):
        self.change("a.yml", "docs/design-system.md")
        self.run_cli("check")
        self.assertEqual(self.runs("check"), [])

    def test_a_deleted_mockup_file_still_runs_it(self):
        self.repo.listed = {scope: [PAGE] for scope in self.repo.listed}
        status, output = self.run_cli("check")
        self.assertEqual(status, 0, output)
        self.assertEqual(len(self.runs("check")), 1)

    def test_fix_rebuilds_the_pages_first(self):
        self.change(PAGE, content="a{}\n")
        self.run_cli("fix")
        self.assertEqual(len(self.runs("build")), 1)
        self.assertLess(
            self.exec.calls.index(self.runs("build")[0]),
            self.exec.calls.index(self.runs("check")[0]),
        )

    def test_each_problem_is_a_finding(self):
        self.change(PAGE, content="a{}\n")
        problems = "css: nothing uses the class '.ghost'\nnote: old page\n1 problem(s) in 33\n"
        self.reply("check", done(1, stdout=problems))
        status, output = self.run_cli("check")
        self.assertEqual(status, 1, output)
        self.assertIn("mockups: page-rule (1)\n  docs/mockups css: nothing uses", output)
        self.assertNotIn("old page", output)

    def test_a_crashed_checker_is_a_tool_problem(self):
        self.change(PAGE, content="a{}\n")
        self.reply("check", done(1, stderr="ModuleNotFoundError: jinja2\n"))
        status, output = self.run_cli("check")
        self.assertEqual(status, 1, output)
        self.assertIn("mockups: ", output)
        self.assertIn("ModuleNotFoundError", output)

    def test_a_failed_build_is_a_tool_problem(self):
        self.change(PAGE, content="a{}\n")
        self.reply("build", done(1, stderr="TemplateSyntaxError\n"))
        status, output = self.run_cli("fix")
        self.assertEqual(status, 1, output)
        self.assertIn("TemplateSyntaxError", output)


if __name__ == "__main__":
    unittest.main()
