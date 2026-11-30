# shafayetahmad.github.io

Source for the academic website of **Shafayet Ahmad Kanon**, a PhD student in Computer Science at the University of Greenwich working on reliable AI for fire safety engineering.

**Live site:** https://www.shafayetahmad.com

The site is built with [Jekyll](https://jekyllrb.com/) and published by GitHub Pages through GitHub Actions, on the custom domain `www.shafayetahmad.com` (set in the repo's Pages settings). `shafayetahmad.github.io` forwards there.

## Where things live

| What | File |
| --- | --- |
| Homepage (intro, publications, projects, experience, education, awards, talks) | `_pages/about.md` |
| News items, newest first | `_data/news.yml` |
| Research notes (the Research Notebook at `/notes/`) | `_posts/`, see [RESEARCH_NOTES.md](RESEARCH_NOTES.md) |
| Articles published elsewhere, listed in the notebook with a link out | `_external_posts/` |
| Notebook settings: content types, callouts, research areas | `_data/notebook.yml` |
| Publication and talk entries shared across pages | `_includes/manuscript.html`, `_includes/nrips-talk.html` |
| Other pages: research, publications, CV, software, notebook | `_pages/` |
| Portrait | `images/shafayet-portrait.webp` |
| Top navigation and sitemap links | `_data/navigation.yml` |
| Site name, profile links and email | `_config.yml` |
| Page styles | `_sass/layout/_academic-profile.scss` |

### Writing a research note

The Research Notebook is at `/notes/`. Each note is a Markdown file in `_posts/`, published at `/notes/<slug>/`.

```bash
python3 scripts/new-note.py "Note title" --type paper-review   # creates an unpublished note
bundle exec jekyll serve --unpublished --drafts                 # preview, including unpublished notes
```

A note is published only when its front matter says `published: true`. A note without that line is not published, and production builds refuse the preview flags. [RESEARCH_NOTES.md](RESEARCH_NOTES.md) explains the front matter, templates, callouts, wiki links, citations, search, the publication safeguards and how to convert notes from Obsidian.

The homepage shows the 3 newest notes when any are published. `/blog/` and `/classic/notes/` redirect to `/notes/`. The four older articles are kept unpublished in `_posts/`.

### Adding a news item

Add an entry at the top of `_data/news.yml`:

```yaml
- date: "2026-12"
  text: Presented a poster at <a href="https://example.org">Example Conference</a>.
```

`text` can contain HTML. The homepage news box updates from this file.

### Making a CV PDF

The site does not publish a CV PDF. To make one for yourself, print the CV page to A4:

```bash
JEKYLL_ENV=production bundle exec jekyll build
python3 scripts/make-cv-pdf.py
```

The PDF is saved to `cv-pdf/`, which git ignores. This needs Playwright (`pip install playwright` and `python3 -m playwright install chromium`).

## Preview locally

You need Ruby with Bundler, and Node.js.

```bash
bundle config set --local path vendor/bundle
bundle install
npm install
npm run build:js          # builds assets/js/main.min.js
bundle exec jekyll serve -l -H localhost
```

Then open http://localhost:4000. Changes to `_config.yml` need a restart.

With Docker instead: `docker compose up`, then open http://localhost:4000. The `.devcontainer` folder sets up the same environment in VS Code.

## Publishing

Pushing to `master` builds and deploys the site with `.github/workflows/jekyll.yml`. Pull requests run the same build and checks, but they do not deploy. The checks cover every page and homepage section, the notebook pages and redirects, that source files are not deployed, and the publication safety tests in `scripts/test-notes.sh`.

## Credits and licence

Built on the [AcademicPages](https://github.com/academicpages/academicpages.github.io) theme, a fork of [Minimal Mistakes](https://mademistakes.com/work/minimal-mistakes-jekyll-theme/), both MIT-licensed (see `LICENSE`). Design based on [Rikiya Takehi's website](https://rikiyat.github.io/).

The theme code is under the MIT licence. The text, photos and CV are © Shafayet Ahmad Kanon.
