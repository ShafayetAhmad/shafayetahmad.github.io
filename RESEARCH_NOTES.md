# Research Notebook

How the Research Notebook at [/notes/](https://www.shafayetahmad.com/notes/) works, how to write and publish a note, and how to maintain the system. This file is not deployed to the website.

## Contents

1. [Publishing your first note](#1-publishing-your-first-note)
2. [Architecture](#2-architecture)
3. [Files](#3-files)
4. [Front matter](#4-front-matter)
5. [Content types and templates](#5-content-types-and-templates)
6. [Research areas and tags](#6-research-areas-and-tags)
7. [Writing notes: Markdown and Obsidian](#7-writing-notes-markdown-and-obsidian)
8. [Links between notes](#8-links-between-notes)
9. [Citations and references](#9-citations-and-references)
10. [Search](#10-search)
11. [Publication safeguards](#11-publication-safeguards)
12. [Local preview](#12-local-preview)
13. [Deployment](#13-deployment)
14. [Repository privacy and research confidentiality](#14-repository-privacy-and-research-confidentiality)
15. [Troubleshooting](#15-troubleshooting)
16. [Known limitations](#16-known-limitations)
17. [Design decisions](#17-design-decisions)

## 1. Publishing your first note

1. Write the note privately in Obsidian.
2. Check it is accurate and that it contains nothing confidential (see [section 14](#14-repository-privacy-and-research-confidentiality)).
3. Create the file:

   ```bash
   python3 scripts/new-note.py "Your note title" --type paper-review
   ```

   This writes `_posts/<today>-<slug>.md` from the paper review template, with `published: false`. Use `--list-types` to see the types, `--slug` to choose the address and `--date` to set the date.
4. Paste your Obsidian text below the front matter. Fill in `title`, `summary`, `categories` and `tags`, and the `paper` block for a paper review. Delete template sections you do not use.
5. Copy any images or files into `assets/notes/<slug>/` and link them with relative paths: `![Alt text](figure.png "Caption")`.
6. Preview it: `bundle exec jekyll serve --unpublished --drafts`, then open http://localhost:4000/notes/.
7. When it is ready, change the note to `published: true`.
8. Check: `JEKYLL_ENV=production bundle exec jekyll build` and `bash scripts/test-notes.sh`.
9. Commit on a branch, open a pull request, and merge it. Merging to `master` deploys the site.

## 2. Architecture

The notebook is part of the existing Jekyll site. It adds no framework, database, server or paid service.

- **Notes are Jekyll posts.** Each note is a Markdown file in `_posts/`. They render with the `note` layout at `/notes/<slug>/`.
- **Articles published elsewhere** (Medium, Hashnode) can be listed with a file in `_external_posts/`. The list links out to them, and no page is built.
- **One plugin**, `_plugins/research_notes.rb`, does the work Liquid cannot do: the publication safeguard, validation, Markdown extensions (callouts, wiki links, citations), backlinks, related notes, area and tag pages, and the search index. GitHub Pages builds the site with GitHub Actions, so custom plugins run.
- **One configuration file**, `_data/notebook.yml`, holds the content types, callout types, suggested research areas, reading paths and display settings.
- **Two small scripts**, with no dependencies, add features in the browser. `assets/js/notebook/notebook.js` adds search, filters and sorting on `/notes/`. `assets/js/notebook/note.js` adds copy buttons, the table of contents highlight and maths on note pages. Without JavaScript, every note is still listed and readable.
- **Styles** are in `_sass/layout/_notebook.scss`. They reuse the colour variables and dark theme from `_sass/layout/_academic-profile.scss`.

### What the plugin does, in order

1. **Production guard.** Stops a production build that uses `--unpublished` or `--drafts`.
2. **Selection.** Keeps only notes and external posts with `published: true` that are not dated in the future. Everything else is removed before any page, feed, sitemap or index is made.
3. **Validation.** Checks every published note (see [section 11](#11-publication-safeguards)).
4. **Normalising.** Works out the type label, reading time, the "updated" date from `modified`, paper details, and links to areas and tags.
5. **Links.** Resolves wiki links, finds backlinks, and ranks related notes.
6. **Generated pages.** Builds `/notes/category/<slug>/`, `/notes/tag/<slug>/` and `/notes/search.json`.
7. **Attachments.** Drops files under `assets/notes/<folder>/` and `images/blog/<folder>/` that no published note uses.
8. **Rendering hooks.** Before conversion, it removes comments and converts callouts, wiki links, citations and inline maths. After conversion, it adds figure captions, table wrappers, heading anchors and the table of contents.

## 3. Files

```text
_posts/                      Research notes (one Markdown file each)
_drafts/                     Drafts, built only with --drafts
_drafts/demo/                Three demonstration notes (never published)
_external_posts/             Articles published elsewhere, listed with a link out
_templates/notes/            Templates for each content type (not built)
_data/notebook.yml           Types, callouts, areas, reading paths, settings
_plugins/research_notes.rb   Publication safeguard and notebook features
_layouts/note.html           A note page
_layouts/notes-archive.html  An area or tag page
_layouts/post.html           Kept so `layout: post` still works
_pages/notes.html            The /notes/ page (also serves the /blog/ redirects)
_includes/note-item.html     One entry in a list of notes
_includes/note-paper.html    The paper details box
_includes/notes-count.html   Number of listed notes, for the homepage
_sass/layout/_notebook.scss  Notebook styles
assets/js/notebook/          Notebook scripts
assets/notes/<slug>/         Images and files for a note
images/blog/<folder>/        Images of the older articles
scripts/new-note.py          Creates a note from a template
scripts/test-notes.sh        Publication safety tests (also run in CI)
```

## 4. Front matter

Only `title` and `published: true` are needed to publish. Everything else is optional and is shown only when filled in.

```yaml
---
title: "Research Note Title"
summary: "One or two sentences for lists, search and link previews."
date: 2026-12-01            # Usually from the file name; set here to override
modified: 2026-12-10        # Shown as "Updated" when later than `date`
slug: research-note-title   # Optional. Sets the address /notes/<slug>/
type: paper-review          # A key from `types` in _data/notebook.yml
published: false            # Must be exactly `true` to publish
featured: false             # true lists the note under "Featured"
categories: [AI Safety and Reliability]          # Research areas
tags: [Large Language Models, Mechanistic Interpretability]
related_notes: [another-note-slug]
aliases: [Other name]       # Other names wiki links may use
math: true                  # Allows $inline$ maths
citation_style: author-year # Default: numbered
paper:                      # Or `papers:` with a list of these
  title: ""
  authors: []
  year:
  venue: ""
  status: ""                # e.g. Preprint
  doi: ""
  arxiv: ""
  url: ""
  code: ""
  datasets: []              # URLs, or {name: ..., url: ...}
references: []              # See section 9
header:
  image: blog/folder/cover.webp   # Social preview image, relative to /images/
original_url: https://...         # For articles first published elsewhere
original_source: Medium
redirect_from: [/old/address/]    # Old addresses that should lead here
---
```

**Stable addresses.** The address comes from the file name (without the date), or from `slug`. Changing the title does not change the address. If you rename a published note's file, add the old address to `redirect_from`.

**Reading time** is worked out automatically. **Excerpt:** the summary is used in lists and the RSS feed. Without a summary, the first 50 words of the cleaned text are used.

## 5. Content types and templates

Types are listed under `types` in `_data/notebook.yml`. To add a type, add an entry with a `label` and, optionally, a `template` name. No code changes are needed.

| Type key | Label | Template |
| --- | --- | --- |
| `paper-review` | Paper Review | `paper-review.md` |
| `literature-review` | Literature Review | `literature-review.md` |
| `research-essay` | Research Essay | `research-essay.md` |
| `technical-note` | Technical Note | `technical-note.md` |
| `experiment` | Experiment | `experiment.md` |
| `tutorial` | Tutorial | `tutorial.md` |
| `reading-list` | Reading List | `reading-list.md` |
| `open-question` | Open Research Question | `open-question.md` |
| `reflection` | Research Reflection | `note.md` |
| `perspective` | Perspective | `note.md` |
| `note` | Note (the default) | `note.md` |

Every template section is optional. Template guidance is written as `%% … %%` comments, which are removed when the site is built, so a forgotten comment is never published.

## 6. Research areas and tags

- `categories` are broad **research areas**, such as "AI Safety and Reliability". `tags` are specific **topics**, such as "Mechanistic Interpretability". A note can have several of each.
- `areas` in `_data/notebook.yml` is a suggested vocabulary, not a fixed list. Any name works. The list sets the order of areas on `/notes/`, and groups each area's listed topics under it. Other tags appear under "Other tags".
- Area and tag pages (`/notes/category/<slug>/`, `/notes/tag/<slug>/`) exist only for names that a published note uses. So there are no empty pages, and nothing from unpublished notes appears.
- Keep spelling consistent: "Large Language Models" and "Large language models" are different tags.

**Reading paths** are ordered lists of notes under `reading_paths` in `_data/notebook.yml`. A path appears once at least two of its notes are published.

## 7. Writing notes: Markdown and Obsidian

Notes are plain Markdown (kramdown with GitHub Flavoured Markdown). Liquid tags in notes are not run, so code containing `{{ }}` is safe.

| Feature | Syntax | Notes |
| --- | --- | --- |
| Headings, lists, tables, task lists | GFM | Tables scroll sideways on small screens. |
| Footnotes | `text[^1]` and `[^1]: note` | |
| Code | Fenced with a language | Highlighted by Rouge, with a copy button. |
| Display maths | `$$ … $$` on its own lines | Rendered by KaTeX. `\tag{1}` numbers an equation. |
| Inline maths | `$$x$$` always; `$x$` with `math: true` | `$x$` is off by default so prices like $5 are safe. |
| Diagrams | ` ```mermaid ` blocks | Drawn in the browser, in light or dark theme. |
| Images | `![Alt](figure.png)` | Relative paths point to `assets/notes/<slug>/`. |
| Figure captions | `![Alt](figure.png "Caption text")` | An image alone in a paragraph, with a title, becomes a captioned figure. |
| Attachments | `[Data](results.csv)` | Relative links to common file types point to `assets/notes/<slug>/`. |
| Callouts | `> [!interpretation] Optional title` | See below. |
| Foldable callouts | `> [!question]-` (closed) or `> [!question]+` (open) | |
| Wiki links | `[[slug]]`, `[[Title]]`, `[[slug\|text]]`, `[[slug#Heading]]` | See section 8. |
| Image embeds | `![[figure.png]]`, `![[figure.png\|Alt text]]` | Same as a relative image. |
| Comments | `%% private %%`, `<!-- private -->` | Removed before building. |
| Links to other notes | `[text](Other note.md)` | Resolved like wiki links. |

**Callouts.** Callouts separate what the paper's authors say from my own reading. Each shows its type as a written label and an icon. Its border style also shows whose statement it is, so the meaning does not depend on colour.

| Type | Label | Whose statement | Border |
| --- | --- | --- | --- |
| `claim` | Authors' claim | the paper's authors | solid |
| `key-finding` | Key finding | the paper's authors | solid |
| `established` | Established finding | the field | double |
| `definition` | Definition | neutral | solid |
| `interpretation` | My interpretation | mine | dashed |
| `critique` | Critical observation | mine | dashed |
| `limitation` | Limitation | mine | dashed |
| `research-gap` | Research gap | mine | dashed |
| `hypothesis` | Hypothesis (unverified) | mine | dashed |
| `question` | Open research question | mine | dashed |
| `direction` | Proposed research direction | mine | dashed |
| `reproducibility` | Reproducibility concern | mine | dashed |
| `important` | Important note | neutral | solid |
| `note` | Note | neutral | solid |

Obsidian's `info`, `tip`, `warning`, `abstract`, `example` and `quote` callouts also work, as aliases. Add or rename callouts in `_data/notebook.yml`.

**Not supported:** transclusion of other notes (`![[Other note]]` becomes a link), block references (`[[note#^block]]` links to the note), Dataview queries, Obsidian canvas files, and Obsidian's `==highlight==` syntax (use `<mark>…</mark>`). Convert these by hand before publishing.

**Converting an Obsidian note:**

1. Copy the `.md` file into `_posts/` as `YYYY-MM-DD-slug.md`, or start from `scripts/new-note.py` and paste the text in.
2. Add the front matter, with `published: false` while you check it.
3. Copy only the images the note uses into `assets/notes/<slug>/`. Wiki-style image embeds and relative paths then work unchanged.
4. Check that every `[[link]]` points to a published note. Links to anything else become plain text, and the local build prints a warning listing them.
5. Remove any remaining private material, then preview.

## 8. Links between notes

- **Wiki links** match a published note by its slug, its file name (with or without the date), its title or one of its `aliases`. Matching ignores case.
- **A link to a note that is not published**, or that does not exist, becomes plain text: the alias if there is one, otherwise the text as written. It never becomes a link, and no address or title of an unpublished note is written into the page. Local builds print a warning. Production builds do not, so private note names do not appear in public CI logs.
- **Backlinks.** "Notes that link here" lists published notes that link to the note, by wiki link, relative `.md` link or a `/notes/<slug>/` link.
- **Related notes** are ranked by a fixed score. An explicit relation in `related_notes` (either direction) scores 5. A link either way scores 3. Each shared area scores 2, and each shared tag scores 1. Ties go to the newer note, then the title. The top five are shown, with the reason ("related; linked; shares AI Safety").

## 9. Citations and references

List references in the front matter and cite them in the text with `[@id]` or `[@a; @b]`:

```yaml
references:
  - id: olah2020
    authors: [Chris Olah, Nick Cammarata]
    year: 2020
    title: "Zoom In: An Introduction to Circuits"
    venue: Distill
    doi: 10.23915/distill.00024.001   # Becomes a doi.org link
    arxiv: "2001.00000"               # Becomes an arxiv.org link
    url: https://...
    short: Olah et al., 2020          # Optional author–year label
    text: "Full formatted reference"  # Optional; replaces the generated one
    bibtex: |                         # Optional; shown in a collapsible box
      @article{...}
```

- Citations are numbered `[1]` in order of first use. With `citation_style: author-year` they look like (Olah et al., 2020). Each links to its entry in the References list, which links back.
- References are shown exactly as entered. Nothing is looked up or generated, so check the details against the source.
- An unknown `[@id]` shows as `?id` and the local build warns.
- Footnotes (`[^1]`) work alongside citations.

**Citing a note.** Each note ends with a "Cite this note" section. It has a plain citation, a BibTeX `@misc` entry, and buttons to copy the link, the citation or the BibTeX. The entry gives the author from `_config.yml`, the title, the year and the address. It also says "Research note, not peer reviewed", the last-updated date, and the date it was accessed (filled in by the browser). Notes are never presented as journal or conference papers.

## 10. Search

`/notes/search.json` is built with the site. It contains, for published notes only: title, summary, type, areas, tags, paper and reference titles and authors, and the first 6,000 characters of text (set by `search_text_limit`). The page downloads it only when someone first uses the search box.

Matching is case-insensitive, ignores accents, and matches the start of words. Every word typed must match. "Best match" ranks title matches highest, then papers, areas and tags, then summary, then text. Search, filters and sort are kept in the address, for example `/notes/?q=rag&type=paper-review`, so they can be shared. Press `/` to jump to the search box.

Without JavaScript, the filters stay hidden and every note is listed, newest first. Area and tag pages work without JavaScript.

At a few hundred notes the index is a few hundred kilobytes. If it grows too large, lower `search_text_limit`, or move to Pagefind (see [section 17](#17-design-decisions)).

## 11. Publication safeguards

**The rule:** a note or external post is published only when its front matter has `published: true` (the YAML boolean) and its date is not in the future. These are not published:

| Front matter | Result |
| --- | --- |
| `published: true` | Published |
| `published: false` | Not published (Jekyll does not even read it) |
| no `published` field | Not published (Jekyll would publish it by default; the plugin removes it) |
| `published: "true"`, `"yes"`, empty, or anything else | Not published, with a warning in local builds |
| `published: true` with a future date | Not published until a build after that date |
| a file in `_drafts/` | Not published |
| `demo: true` with `published: true` | The build stops |

Unpublished notes are removed before anything is generated. So they are absent from HTML pages, the search index, RSS, the XML and HTML sitemaps, area and tag pages, related notes, backlinks, structured data and redirects. Their attachments in `assets/notes/` and `images/blog/` are not deployed either.

**Validation of published notes** stops the build if a note:
- has no `title` in its front matter;
- has a `type` that is not listed in `_data/notebook.yml`;
- has the same address as another note;
- is a demonstration note.

It warns about a missing summary, a non-boolean `featured`, and a `modified` date earlier than `date`.

**Tests.** `bash scripts/test-notes.sh` builds a temporary copy of the site (outside the repo) with test notes containing unique marker strings. It checks every output file for leaks, checks that the published test note appears where it should, and checks that each invalid setup stops the build. GitHub Actions runs it on every pull request and push.

**Future dates.** `future: true` in `_config.yml` stays as it was for the rest of the site. The plugin applies its own future-date rule to notes. A future-dated note appears at the first build after its date. Builds only happen on a push or a manual run, so to publish on a date, run the workflow on that day.

## 12. Local preview

```bash
bundle exec jekyll serve --unpublished --drafts
```

This shows unpublished notes, drafts and the demonstration notes, each marked "Not published", with a banner at the top of the page. The /notes/ page also says it is a preview. Production builds (`JEKYLL_ENV=production`) refuse these flags, so a preview can never be deployed by mistake.

`bundle exec jekyll serve` alone shows the site as it will be published.

## 13. Deployment

The workflow is unchanged: pushing to `master` runs `.github/workflows/jekyll.yml`, which builds, checks and deploys to GitHub Pages. Pull requests run the same build and checks without deploying. The checks now also cover the notebook pages, the redirects, valid JSON and XML, that source files are not deployed, and `scripts/test-notes.sh`.

Local equivalent:

```bash
bundle install
npm install && npm run build:js
JEKYLL_ENV=production bundle exec jekyll build
bash scripts/test-notes.sh
```

## 14. Repository privacy and research confidentiality

The system works with a public or a private source repository. It does not read anything from GitHub at runtime. The deployed site contains only generated files: no Markdown sources, templates, plugins, scripts or this file. The citation and BibTeX use the site address, never the repository.

Keep in mind:

- **The website is public even if the repository is private.** Everything published, including HTML, CSS, JavaScript, `search.json` and images, can be read by anyone.
- **Making a public repository private does not undo the past.** Clones, forks and copies taken while it was public, and caches or archives of it, remain.
- **A private repository is not a safe place for confidential research.** Unpublished notes in `_posts/` with `published: false` never reach the website. But they are in the repository, visible to anyone with access, and in its history for good. Keep confidential material, unpublished hypotheses you want to protect, supervisor communications, sensitive data and private project documents in your private Obsidian vault, not in this repository.
- **Never publish** confidential research material, unpublished novel ideas you have not decided to share, private communications, sensitive experimental data, commercially sensitive details or personal information.
- **CI logs.** If the repository is public, its Actions logs are public. Production builds therefore print only counts, never the names of unpublished notes.
- **Obsidian.** The website does not connect to, sync with or read the Obsidian vault. Only files you copy into the repository are used.

## 15. Troubleshooting

| Problem | Cause and fix |
| --- | --- |
| A note does not appear | Is it `published: true` (not `"true"`)? Is its date in the future? Run `bundle exec jekyll build` and read the "Research notes:" lines. |
| Build stops with "Research notes: …" | The message names the file and the problem: missing title, unknown type, duplicate address, or a demo note set to published. |
| "--unpublished and --drafts are for local previews only" | You ran a production build with preview flags. Drop the flags, or drop `JEKYLL_ENV=production`. |
| A wiki link shows as plain text | The target is not published, or the name does not match. Use the slug, or add the name to the target's `aliases`. |
| An image does not show | Relative images must be in `assets/notes/<slug>/`, where `<slug>` is the note's address. |
| Maths shows as TeX | Use `$$…$$`, or set `math: true` for `$…$`. KaTeX loads from jsDelivr, so check the browser can reach it. |
| `[@id]` shows as `?id` | No reference with that `id` in the front matter. |
| A Mermaid diagram does not draw | Check the diagram syntax at mermaid.live. Mermaid loads from jsDelivr. |
| Liquid code shows in a note | Intended: notes are not run through Liquid. |

## 16. Known limitations

- **Search** uses word-start matching, not fuzzy matching or stemming: "model" finds "models", but "modelling" does not find "model". Only the first 6,000 characters of each note are indexed.
- **Inline `$…$` maths** needs `math: true`. Equation auto-numbering is not supported; use `\tag{}`.
- **External scripts.** KaTeX and Mermaid load from jsDelivr, pinned to exact versions. KaTeX is checked with integrity hashes. Mermaid is an ES module with many chunks, so it cannot be.
- **Not supported:** Obsidian transclusion, block references, Dataview and canvas.
- **Future-dated notes** appear only when the site is next built after their date.
- **Ruby version.** The plugin was tested locally with Ruby 3.3; CI uses Ruby 3.1. It uses no features newer than Ruby 2.7.
- **No knowledge graph** yet (see below).

## 17. Design decisions

- **Posts, not a new collection.** Notes reuse `_posts/`: dates in file names, previous and next links, RSS through jekyll-feed, and the existing articles all keep working. A separate collection would have meant redoing these, for no gain.
- **A plugin, not Liquid.** The publication rule must hold before feeds and sitemaps are generated. Backlinks and related notes need data across all notes. Both are reliable only in Ruby. Liquid templates stay simple.
- **A JSON index, not Pagefind or Fuse.js.** It needs no build step or dependency, the index holds only published notes, and it works well into the hundreds of notes. Pagefind (a post-build indexer) would be the next step for thousands of long notes; it would add an `npx pagefind` step to the workflow.
- **Callouts in Obsidian syntax**, rendered as labelled blocks whose border style differs by voice, so they work in both themes and without colour.
- **Deferred: interactive knowledge graph.** Backlinks, related notes, topic pages and reading paths already connect notes. A graph view would need a large script for little benefit until there are many published notes. It could later be built from `search.json` plus a links field.
- **Deferred: advanced search ranking** (fuzzy matching, stemming) and Obsidian export tooling. Copying a file and checking its links is quick enough for now.
- **Existing articles.** The four older articles keep their dates, sources, images and `published: false`. Each has a type, areas and tags, and a `redirect_from` for its old `/blog/` address, which takes effect only when it is published.
