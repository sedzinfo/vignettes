# TODO

- Front matter: AGENTS.md allows only `title`, `description` and `author`, but 31 pages have more
  (found 15/12/2026, counted again 17/12 with the `.rmd` pages). Moving a page's headings down one
  level replaces `shift-heading-level-by` and `toc-depth`, as in `example/EXAMPLE_TIRT_SCORING.Rmd`;
  the others need your decision.
  - `shift-heading-level-by`: `cat_irt_eap/eap_*.Rmd` (6 pages, with `toc-depth` too),
    `example/EXAMPLE_MEASUREMENT_INVARIANCE.rmd`, `example/EXAMPLE_MNIST.rmd`,
    `example/EXAMPLE_MULTITRAIT_MULTIMETHOD.rmd`, `example/EXAMPLE_PARADOX.Rmd`,
    `example/EXAMPLE_REGULARIZED_REGRESSION.Rmd`, `example/EXAMPLE_SIMULATION_catR.rmd`,
    `illustration/ILLUSTRATION_COLOR_CHART.Rmd`, `illustration/ILLUSTRATION_ILLUSIONS.rmd`.
  - `date`: 14 illustration pages (AI_LAYOFFS, ATHENS_HEAT, the five GREEK_* pages,
    NATURAL_DISASTERS and the six WORLD_* pages).
  - `subtitle`: `example/EXAMPLE_PARADOX.Rmd`, `illustration/ILLUSTRATION_SEA_ICE.Rmd`.
  - `lightbox`: `illustration/ILLUSTRATION_BRAIN_SECTIONS.Rmd`, `illustration/ILLUSTRATION_CHAOS.Rmd`.
  - `aliases` (keeps an old address working): `illustration/ILLUSTRATION_AI_LAYOFFS.Rmd`.
  - The four site `index.qmd` pages set `comments: false` and `code-tools: false`.
- Unused figure files (found 16/12/2026): `quarto/example/_freeze/EXAMPLE_TIRT_SCORING/figure-html/`
  still holds the old pictures of the ten TIRT scoring charts that are plotly now (about 1.8 MB):
  `utilities-plot-1.png`, `phi-curve-1.png`, `four-people-plot-1.png`, `dials-plot-1.png`,
  `runaway-plot-1.png`, `surprise-plot-1.png`, `tug-plot-1.png`, `path-plot-1.png`,
  `agreement-plot-1.png` and `sim-plot-1.png`. The page uses only `model-diagram-1.png`,
  `prior-maps-1.png` and `posterior-maps-1.png`, but every render copies the old ones to
  `docs/example/EXAMPLE_TIRT_SCORING_files/figure-html/`. Delete them in both places? Your decision.
- Unused site descriptions (found 17/12/2026): since 17/12 the cards of the landing page show the
  `description` of each site's `index.qmd`, which `build_index.py` keeps to 160 characters at most.
  Nothing shows the `website: description` of the four `_quarto.yml` files any more (every page has
  its own description). The illustration one had grown to 1,596 characters, because every new page
  added its topic to it (the page notes in `styling.md`). Delete the four, so that new pages stop
  adding to them? Your decision.
- Python bytecode in git (found 17/12/2026): `.github/scripts/__pycache__/build_feed.cpython-313.pyc`
  and `build_index.cpython-313.pyc` were committed (7/12), and `.gitignore` has no `__pycache__/`. A run
  with Python 3.13 rewrites them. Untrack them and add `__pycache__/` to `.gitignore`? Your decision.
- `example/EXAMPLE_TIRT.rmd` (made over 17/12/2026 as "Thurstonian IRT Scoring with thurstonianIRT"):
  the three semPlot path diagrams (estimates, standardized estimates, paths) are now in a closed box
  at the end of the page. Their labels cover each other, and the loadings chart shows the same
  estimates. Keep them, or remove them? Your decision.
- `illustration/R/code_golemworldbank.R` (found 17/12/2026) is a copy of `indicator_change()`, which
  golemworldbank renamed `compute_indicator_change()` on 17/12. The copy still works under the old
  name. To follow the package, copy the function again from `golemworldbank/R/fct_change.R` with
  its commit id, and use the new name in `illustration/ILLUSTRATION_EURO_CRISIS.Rmd` (lines 36,
  361, 363, 367, 438 and 448) and `illustration/ILLUSTRATION_GREECE_SINCE_2000.Rmd` (lines 35, 298,
  300, 314, 383 and 400), then render both pages again. Their text and Packages lists name
  `indicator_change()` of golemworldbank, a page its site will not have after the rebuild. The
  header of the copy also says that golemworldbank keeps its data in Git LFS, which it no longer
  does.
