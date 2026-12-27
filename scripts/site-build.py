"""Builds the product site from site-src/ into a folder of plain files."""

import json
import shutil
import sys
from pathlib import Path

from jinja2 import Environment, FileSystemLoader, StrictUndefined, TemplateError
from markdown_it import MarkdownIt
from markupsafe import Markup

REPO = Path(__file__).resolve().parent.parent
SOURCE = REPO / "site-src"
PAGE_ADDRESS = "https://mshardul.github.io/MediaGrabber/"


def privacy_notes():
    text = (REPO / "PRIVACY.md").read_text(encoding="utf-8")
    markdown = MarkdownIt("commonmark", {"html": False})
    intro, *parts = text.split("\n## ")
    sections = []
    for part in parts:
        title, _, body = part.partition("\n")
        sections.append(
            {
                "id": title.strip().lower().replace(" ", "-"),
                "title": title.strip(),
                "html": Markup(markdown.render(body)),
            }
        )
    intro = "\n".join(line for line in intro.splitlines() if not line.startswith("# "))
    return {"intro": Markup(markdown.render(intro)), "sections": sections}


def placement(name):
    if name == "index":
        return Path("index.html"), "", PAGE_ADDRESS
    # The host serves this page at any depth, so only paths from its root resolve.
    if name == "404":
        root = "/" + PAGE_ADDRESS.split("/", 3)[3]
        return Path("404.html"), root, PAGE_ADDRESS + "404.html"
    return Path(name, "index.html"), "../", f"{PAGE_ADDRESS}{name}/"


def clear(out):
    if not out.exists():
        return
    # Guards a mistyped folder: only an empty one or an earlier build is emptied.
    if any(out.iterdir()) and not (out / "index.html").is_file():
        raise OSError(f"{out} is not an earlier build, so it was not emptied")
    shutil.rmtree(out)


def build(out):
    environment = Environment(
        loader=FileSystemLoader(SOURCE),
        autoescape=True,
        undefined=StrictUndefined,
        keep_trailing_newline=True,
    )
    shared = {
        "privacy": privacy_notes(),
        "help_groups": json.loads((SOURCE / "data" / "help.json").read_text(encoding="utf-8")),
    }
    clear(out)
    shutil.copytree(SOURCE / "static", out, ignore=shutil.ignore_patterns(".DS_Store"))
    for template in sorted((SOURCE / "pages").glob("*.html")):
        target, root, address = placement(template.stem)
        page = "home" if template.stem == "index" else template.stem
        rendered = environment.get_template(f"pages/{template.name}").render(
            shared, root=root, page=page, address=address
        )
        (out / target).parent.mkdir(parents=True, exist_ok=True)
        (out / target).write_text(rendered, encoding="utf-8")


def main():
    arguments = sys.argv[1:]
    if len(arguments) > 1:
        print("usage: site-build.py [output folder]", file=sys.stderr)
        return 1
    out = Path(arguments[0]) if arguments else REPO / "build" / "site"
    try:
        build(out)
    except (OSError, ValueError, TemplateError) as error:
        print(f"site build failed: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
