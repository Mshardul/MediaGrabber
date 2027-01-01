import re
from pathlib import Path

from checks.tools import Exec, Finding, RunResult

_FOLDER = "docs/mockups"
_SUMMARY = re.compile(r"^\d+ problem\(s\) in ")
_GENERATED = ("screens.html", "screens/*.html", "explore/*.html")


def mockup_paths(paths: list[str]) -> list[str]:
    return [path for path in paths if path.startswith(f"{_FOLDER}/")]


def check_mockups(root: Path, fix: bool, executor: Exec) -> RunResult:
    result = RunResult()
    before = _pages(root)
    scripts = ("build", "check") if fix else ("check",)
    for script in scripts:
        argv = [str(root / ".venv/bin/python"), "-B", f"{_FOLDER}/{script}.py"]
        try:
            done = executor.run(argv, root)
        except OSError as error:
            result.broken.append(f"mockups: could not run: {error}")
            break
        output = done.stdout + done.stderr
        result.log += f"$ {' '.join(argv)}\n[exit {done.returncode}]\n{output}"
        lines = done.stdout.splitlines()
        reported = script == "check" and any(map(_SUMMARY.match, lines))
        if done.returncode != 0 and not reported:
            tail = output.splitlines()[-20:]
            result.broken.append("\n".join([f"mockups: {script}.py failed", *tail]))
            break
        if done.returncode != 0:
            result.findings += [
                Finding("mockups", "page-rule", _FOLDER, None, line)
                for line in lines
                if not line.startswith("note:") and not _SUMMARY.match(line)
            ]
    after = _pages(root)
    result.edited = sorted(path for path in before | after if before.get(path) != after.get(path))
    return result


def _pages(root: Path) -> dict[str, bytes]:
    return {
        page.relative_to(root).as_posix(): page.read_bytes()
        for pattern in _GENERATED
        for page in (root / _FOLDER).glob(pattern)
    }
