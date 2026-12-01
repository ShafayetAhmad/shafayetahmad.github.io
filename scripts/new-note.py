#!/usr/bin/env python3
"""Create a new, unpublished research note from a template.

    python3 scripts/new-note.py "Title of the note"
    python3 scripts/new-note.py "Title" --type paper-review
    python3 scripts/new-note.py "Title" --slug short-slug --date 2026-12-01
    python3 scripts/new-note.py --list-types

The note is written to _posts/<date>-<slug>.md with `published: false`.
Its address will be /notes/<slug>/. Images and files for the note go in
assets/notes/<slug>/ and can be linked with relative paths, e.g. ![](figure.png).
Needs only the Python standard library.
"""
import argparse
import datetime
import pathlib
import re
import sys
import unicodedata

ROOT = pathlib.Path(__file__).resolve().parent.parent
TEMPLATES = ROOT / "_templates" / "notes"
CONFIG = ROOT / "_data" / "notebook.yml"


def note_types():
    """Reads the type keys and templates from _data/notebook.yml without PyYAML."""
    types, current, in_types = {}, None, False
    for line in CONFIG.read_text(encoding="utf-8").splitlines():
        if re.match(r"^types:\s*$", line):
            in_types = True
            continue
        if in_types and re.match(r"^\S", line):
            break
        if not in_types:
            continue
        m = re.match(r"^  ([a-z0-9-]+):\s*$", line)
        if m:
            current = m.group(1)
            types[current] = "note"
            continue
        m = re.match(r"^    template:\s*([a-z0-9-]+)\s*$", line)
        if m and current:
            types[current] = m.group(1)
    return types


def slugify(text):
    text = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode()
    text = re.sub(r"[^a-zA-Z0-9]+", "-", text.lower()).strip("-")
    return re.sub(r"-{2,}", "-", text)


def existing_slugs():
    slugs = {}
    for folder in ("_posts", "_drafts"):
        for path in (ROOT / folder).rglob("*.md"):
            stem = re.sub(r"^\d{4}-\d{2}-\d{2}-", "", path.stem)
            slugs[stem] = path
            m = re.search(r"^slug:\s*['\"]?([^'\"\n]+)", path.read_text(encoding="utf-8"), re.M)
            if m:
                slugs[m.group(1).strip()] = path
    return slugs


def main():
    types = note_types()
    parser = argparse.ArgumentParser(description="Create a new, unpublished research note.")
    parser.add_argument("title", nargs="?", help="Title of the note")
    parser.add_argument("--type", default="note", help="Content type (see --list-types)")
    parser.add_argument("--slug", help="Address of the note: /notes/<slug>/. Defaults to one made from the title.")
    parser.add_argument("--date", default=datetime.date.today().isoformat(), help="Publication date, YYYY-MM-DD")
    parser.add_argument("--list-types", action="store_true", help="List the content types and exit")
    args = parser.parse_args()

    if args.list_types:
        for key, template in types.items():
            print(f"{key:20} template: {template}.md")
        return 0
    if not args.title:
        parser.error("give the note a title")
    if args.type not in types:
        parser.error(f"unknown type '{args.type}'. Choose from: {', '.join(types)}")
    if not re.match(r"^\d{4}-\d{2}-\d{2}$", args.date):
        parser.error("--date must look like 2026-12-01")

    slug = slugify(args.slug or args.title)
    if not slug:
        parser.error("could not make a slug from the title; pass --slug")
    taken = existing_slugs()
    if slug in taken:
        print(f"A note with the slug '{slug}' already exists: {taken[slug].relative_to(ROOT)}", file=sys.stderr)
        print("Choose another title or pass --slug.", file=sys.stderr)
        return 1

    template = TEMPLATES / f"{types[args.type]}.md"
    text = template.read_text(encoding="utf-8")
    title = args.title.replace("\\", "\\\\").replace('"', '\\"')
    text = text.replace("__TITLE__", title).replace("__DATE__", args.date)
    text = re.sub(r"^type: .*$", f"type: {args.type}", text, count=1, flags=re.M)

    target = ROOT / "_posts" / f"{args.date}-{slug}.md"
    target.write_text(text, encoding="utf-8")
    print(f"Created {target.relative_to(ROOT)} (published: false)")
    print(f"Address once published: /notes/{slug}/")
    print(f"Put images and files in assets/notes/{slug}/")
    print("Preview: bundle exec jekyll serve --unpublished --drafts")
    return 0


if __name__ == "__main__":
    sys.exit(main())
