#!/usr/bin/env bash
# Publication safety tests for the Research Notebook.
#
# Copies the site to a temporary folder (outside the repo), adds test notes
# that contain unique marker strings, builds it as production, and checks
# that only explicitly published content appears anywhere in the output:
# HTML, JSON, XML, JavaScript, redirects and copied files. Then checks that
# invalid setups stop the build. The test notes are never written to the repo.
#
#   bash scripts/test-notes.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
SRC="$TMP/src"
OUT="$TMP/out"
FAILED=0

pass() { echo "  ok    $1"; }
fail() { echo "  FAIL  $1"; FAILED=1; }

copy_site() {
  rm -rf "$SRC"
  mkdir -p "$SRC"
  tar -C "$ROOT" --exclude=./_site --exclude=./vendor --exclude=./node_modules --exclude=./.git \
      --exclude=./.jekyll-cache --exclude=./.bundle -cf - . | tar -C "$SRC" -xf -
}

build() {
  # Runs from the repo so Bundler finds the gems; builds the copy.
  (cd "$ROOT" && JEKYLL_ENV=production bundle exec jekyll build --quiet --source "$SRC" --destination "$OUT" "$@")
}

note() { # file, front matter lines, body
  printf -- "---\n%s\n---\n\n%s\n" "$2" "$3" > "$SRC/_posts/$1"
}

echo "Publication rules"
copy_site
mkdir -p "$SRC/assets/notes/fixture-published" "$SRC/assets/notes/fixture-private" "$SRC/_external_posts"
echo "FIXTURE_OK_ATTACHMENT" > "$SRC/assets/notes/fixture-published/ok.txt"
echo "LEAK_ATTACHMENT" > "$SRC/assets/notes/fixture-private/secret.txt"

note 2026-01-01-fixture-published.md 'title: "Fixture published FIXTURE_OK_TITLE"
summary: Published fixture.
type: technical-note
published: true
categories: [Fixture Area]
tags: [Fixture Tag]
related_notes: [fixture-private, fixture-missing]' \
'FIXTURE_OK_BODY. Link to [[fixture-private]] and [[Fixture private LEAK_TITLE_PRIVATE|an alias]]. [File](ok.txt)
%% LEAK_OBSIDIAN_COMMENT %%
<!-- LEAK_HTML_COMMENT -->
> [!interpretation]
> FIXTURE_OK_CALLOUT'
note 2026-01-02-fixture-private.md 'title: "Fixture private LEAK_TITLE_PRIVATE"
published: false
tags: [LEAK_TAG_PRIVATE]
redirect_from: [/blog/LEAK_REDIRECT_PRIVATE/]' \
'LEAK_BODY_FALSE [[fixture-published]] ![](secret.txt)'
note 2026-01-03-fixture-missing.md 'title: "LEAK_TITLE_MISSING"
categories: [LEAK_CATEGORY_MISSING]' 'LEAK_BODY_MISSING'
note 2026-01-04-fixture-string.md 'title: "LEAK_TITLE_STRING"
published: "true"' 'LEAK_BODY_STRING'
note 2026-01-05-fixture-quoted-yes.md 'title: "LEAK_TITLE_YES"
published: "yes"' 'LEAK_BODY_YES'
note 2026-01-06-fixture-null.md 'title: "LEAK_TITLE_NULL"
published:' 'LEAK_BODY_NULL'
note 2099-01-01-fixture-future.md 'title: "LEAK_TITLE_FUTURE"
published: true' 'LEAK_BODY_FUTURE'
printf -- "---\ntitle: LEAK_EXTERNAL_TITLE\ndate: 2026-01-01\nexternal_url: https://example.org/leak\n---\n" > "$SRC/_external_posts/leak.md"
mkdir -p "$SRC/_drafts"
printf -- "---\ntitle: LEAK_DRAFT_TITLE\npublished: true\n---\nLEAK_DRAFT_BODY\n" > "$SRC/_drafts/leak-draft.md"

if build; then pass "production build succeeds"; else fail "production build failed"; fi

LEAKS="$(grep -rIl 'LEAK_' "$OUT" || true)"
if [ -z "$LEAKS" ]; then pass "no unpublished marker in any output file"; else fail "unpublished content found in: $LEAKS"; grep -rIo 'LEAK_[A-Z_]*' "$OUT" | sort -u | head; fi
for f in notes/fixture-published/index.html notes/search.json rss.xml sitemap.xml notes/category/fixture-area/index.html notes/tag/fixture-tag/index.html assets/notes/fixture-published/ok.txt; do
  if [ -s "$OUT/$f" ] && grep -q 'FIXTURE_OK\|fixture-published\|Fixture' "$OUT/$f"; then pass "published note present in $f"; else fail "published note missing from $f"; fi
done
[ ! -e "$OUT/notes/fixture-private" ] && pass "no page for published: false" || fail "page built for published: false"
[ ! -e "$OUT/assets/notes/fixture-private" ] && pass "attachments of unpublished notes left out" || fail "attachment of an unpublished note was copied"
grep -q 'wikilink--unresolved' "$OUT/notes/fixture-published/index.html" && pass "link to an unpublished note shown as plain text" || fail "unresolved wiki link not handled"
grep -q 'href="/notes/fixture-private' "$OUT/notes/fixture-published/index.html" && fail "link to an unpublished note was generated" || pass "no link to the unpublished note"
python3 -c "import json,sys; json.load(open(sys.argv[1]))" "$OUT/notes/search.json" && pass "search index is valid JSON" || fail "search index is not valid JSON"
for x in rss.xml sitemap.xml sitemap-index.xml; do
  python3 -c "import sys,xml.dom.minidom as m; m.parse(sys.argv[1])" "$OUT/$x" && pass "$x is well-formed XML" || fail "$x is not well-formed"
done
for f in RESEARCH_NOTES.md README.md AGENTS.md _templates scripts test docker-compose.yaml _plugins _posts _drafts Gemfile package.json; do
  [ ! -e "$OUT/$f" ] && pass "source file $f not deployed" || fail "source file $f is in the output"
done

expect_failure() { # description, then setup commands run in the copy
  local what="$1"
  copy_site
  eval "$2"
  if build >"$TMP/log" 2>&1; then fail "$what: build should have failed"; else pass "$what: build stopped"; fi
}
echo "Validation"
expect_failure "duplicate slug" "note 2026-02-01-dup.md 'title: A
published: true' x; note 2026-02-02-other.md 'title: B
slug: dup
published: true' y"
expect_failure "unknown type" "note 2026-02-01-badtype.md 'title: A
type: blog-post
published: true' x"
expect_failure "missing title" "note 2026-02-01-notitle.md 'published: true' x"
expect_failure "demo note set to published" "note 2026-02-01-demo.md 'title: Demo
demo: true
published: true' x"
copy_site
if build --unpublished >"$TMP/log" 2>&1; then fail "--unpublished in production should be refused"; else pass "--unpublished refused in production"; fi
if build --drafts >"$TMP/log" 2>&1; then fail "--drafts in production should be refused"; else pass "--drafts refused in production"; fi

if [ "$FAILED" -eq 0 ]; then echo "All research note checks passed."; else echo "Some research note checks failed."; exit 1; fi
