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
- The four copies of rwf in `cat_irt_eap/R/code_rwf.R`, `example/R/code_rwf.R`,
  `illustration/R/code_rwf.R` and `validation/R/code_rwf.R` (found 20/12/2026): `cdf()` and
  `cdff()` (lines 2697 and 2833) still call `future::availableCores("mc.cores")`, which future
  deprecates; rwf now calls `parallelly::availableCores()` and restores the caller's plan in
  `cdf()`. Copy the functions again from `rwf/working_functions/FUNCTIONS_CHECK_DATAFRAME.R`?
  Your decision.
- The same four copies of rwf (found 24/12/2026) keep the help pages of the data sets that rwf
  corrected on 24/12/2026, such as "Items are rated on a 1-6 Likert scale" for `df_personality`
  (line 187), which is rated 1-5, and "Sexual Compatibility Data" for `df_sexual_comp`, which is
  the Sexual Compulsivity Scale. Copy `rwf/working_functions/DATA.R` into them again? Your
  decision.
- `validation/VALIDATION_BFI44.rmd` and its script `code/validation_BFI44.R` (found 24/12/2026):
  they reverse the keyed items of `df_personality` with 7 - x ("1-6 scale"; lines 28-35 of the
  page, 17-24 of the script), but the items are rated 1-5, so the reversed items come out one
  point too high and the subscale means the page prints are off (correlations are not affected).
  Line 114 of the page says the scale runs to 6 (*Agree strongly*). Fix: 6 - x and "1 to 5", set
  the single 6 of pers03 (row 180), which is outside the scale, to NA, and render the page again.
- `validation/VALIDATION_OCEAN.rmd` and its script `code/validation_OCEAN.R` (found 24/12/2026):
  they reverse the keyed items of `df_ocean` with 5 - x and keep the 0 codes (missed), so the
  reversed items run 0-4 instead of 1-5 and a missed answer becomes 5 (page lines 29 and 118,
  script lines 12 and 20). Line 116 gives the anchors as *Very Inaccurate* to *Very Accurate*,
  but this test used 1=Disagree, 3=Neutral, 5=Agree (the codebook). And
  `validation/VALIDATION_DESCRIPTIVES_OCEAN.rmd` line 150 quotes the codebook's "6=other
  source", while the data use 5 for it. Fix: set 0 to NA in all 50 items, reverse with 6 - x
  (as rwf's help example of `df_ocean` does), correct the anchors, note the 5 under line 150,
  and render the pages again. Your decision.
- `illustration/ILLUSTRATION_COLOR_CHART.Rmd` (found 24/12/2026): its chunks adapt, and its
  appendix copies, Earl F. Glynn's ColorChart.R (2004-2005), which has never had a license; the
  terms of use of the Stowers Institute's website forbid copying its content (see the COLOR
  PALETTES.R item in rwf's TODO.md). Ask him for a license, replace the code with your own, or
  take the page down? Your decision. Its `author` line says "efg": his name is Earl F. Glynn, and
  his page now exists only in the Wayback Machine:
  https://web.archive.org/web/20161126191558/http://research.stowers-institute.org:80/efg/R/Color/Chart/index.htm
- `illustration/_freeze/ILLUSTRATION_ILLUSIONS/figure-html/` (found 24/12/2026): `fraser-spiral-1.png`,
  `muller-lyer-1.png`, `peripheral-drift-1-1.png` and `whites-illusion-1.png` are pictures made
  under the old chunk labels, which were renamed with the headings on 24/12/2026. No page shows
  them, but rendering still copies them into the site. Delete them? Your decision.
- Licenses of what the pages thank (found 24/12/2026). AGENTS.md wants a check that the license
  of the data and code of others allows publishing. `example/EXAMPLE_GENERALIZED.rmd`,
  `validation/VALIDATION_BFI44.rmd`, `VALIDATION_OCEAN.rmd`, `VALIDATION_DESCRIPTIVES_OCEAN.rmd` and
  `VALIDATION_LATENT_PROFILES.rmd` use rwf's data sets, so the licenses item of rwf's TODO.md
  applies here too: UCLA allows `df_admission` only "for nonprofit purposes", the BFI items, which
  VALIDATION_BFI44 lists, are "for non-commercial uses only", and most of the others state no
  license; `example/data/` holds copies of three of them, so the public repository shares them.
  `illustration/ILLUSTRATION_CLIMATE_HIGHCHARTER.Rmd` follows the 2016 version of Joshua Kunst's
  post, which stated no license; the MIT license that the page quotes covers his revised version
  of 2026. Ask him to confirm? The page also loads Highcharts, which Highsoft gives free only under
  its Personal Use license, "for purposes that are entirely non-commercial, non-professional, and
  for personal enjoyment or self-education" (https://shop.highcharts.com/license-eula): does this
  site count? And the other pages credit their data under a Sources, Data or References heading
  rather than Acknowledgments: keep them, or rename? Your decision.
- `illustration/_freeze/site_libs/` (found 24/12/2026): `highcharts-9.3.1/` and
  `highchart-binding-0.9.5/` are no longer used. Since highcharter 12.6.0, which no longer
  exports `%>%` (so the climate page now uses `|>`), the climate page, the only one that draws
  with Highcharts, loads `highcharts-12.6.2/` and `highchart-binding-12.6.0/`. Delete the two old
  folders? Your decision.
