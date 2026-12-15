# TODO

- Front matter: AGENTS.md allows only `title`, `description` and `author`, but 27 pages have more
  (found 15/12/2026). Moving a page's headings down one level replaces `shift-heading-level-by` and
  `toc-depth`, as in `example/EXAMPLE_TIRT_SCORING.Rmd`; the others need your decision.
  - `shift-heading-level-by` and `toc-depth`: `cat_irt_eap/eap_*.Rmd` (6 pages),
    `example/EXAMPLE_PARADOX.Rmd`, `example/EXAMPLE_REGULARIZED_REGRESSION.Rmd`,
    `example/EXAMPLE_TIRT_SCORING_GR.Rmd`, `illustration/ILLUSTRATION_COLOR_CHART.Rmd`.
  - `date`: `example/EXAMPLE_TIRT_SCORING_GR.Rmd` and 14 illustration pages (AI_LAYOFFS, ATHENS_HEAT,
    the five GREEK_* pages, NATURAL_DISASTERS and the six WORLD_* pages).
  - `subtitle`: `example/EXAMPLE_PARADOX.Rmd`, `illustration/ILLUSTRATION_SEA_ICE.Rmd`.
  - `lightbox`: `illustration/ILLUSTRATION_BRAIN_SECTIONS.Rmd`, `illustration/ILLUSTRATION_CHAOS.Rmd`.
  - `aliases` (keeps an old address working): `illustration/ILLUSTRATION_AI_LAYOFFS.Rmd`.
  - The four site `index.qmd` pages set `comments: false` and `code-tools: false`.
