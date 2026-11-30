# Notes for coding agents

This is Shafayet Ahmad Kanon's personal academic website, built with Jekyll on the AcademicPages theme and deployed to GitHub Pages. It is not the AcademicPages template project, so do not open pull requests against that project.

- Content lives in `_pages/`, `_posts/` (research notes), `_external_posts/` (articles published elsewhere), `_data/news.yml` and the includes listed in `README.md`.
- The Research Notebook (`/notes/`) is documented in `RESEARCH_NOTES.md`. Read it before changing notes, `_plugins/research_notes.rb`, `_data/notebook.yml`, `_layouts/note.html`, `_pages/notes.html` or `assets/js/notebook/`.
- Publication rule: a note or external post is built only with `published: true` (boolean) and a date that is not in the future. Never weaken this, never set `published: true` on a note the owner has not approved, and never publish files in `_drafts/demo/`. Unpublished notes must not reach any output, including pages, feeds, sitemaps, search.json, redirects or attachments.
- Do not put confidential research material in this repository, even when it is private.
- Run `bash scripts/test-notes.sh` after changing anything in the notebook.
- Pages use the `profile` layout (`_layouts/profile.html`). Page styles are in `_sass/layout/_academic-profile.scss`.
- The site is English only. It has a light and a dark theme: it follows the visitor's system setting, and the toggle in the masthead overrides it. Profile colours are CSS custom properties in `_sass/layout/_academic-profile.scss`, with a dark set under `html[data-theme="dark"]`.
- Before opening a pull request, build with `JEKYLL_ENV=production bundle exec jekyll build` and run the output checks in `.github/workflows/jekyll.yml`.
- `assets/js/main.min.js` is generated (`npm run build:js`) and is not committed.
