# TODO

## Example site

The pages reviewed on 2026-12-25 were rendered again on Windows, with newer packages and newer
downloads than the published ones.

### Fonts

- The illustration site still draws in the system's sans font: Arial on Windows, Noto Sans on
  Linux. Copy the Noto Sans registration of `quarto/example/R/code_options.R` into its
  `R/code_options.R`.
- The 11 older pages of the validation site were rendered before its `R/code_options.R` registered
  Noto Sans, so they keep their old figures until they run again. VALIDATION_BFI44's are in Arial.

### Numbers that depend on the machine

A render on the Linux machine brings back the published numbers. The text follows the numbers on
either machine (inline R), so render these again on Linux only if the Linux numbers should stay:

- EXAMPLE_TIRT_SCORING: Chapter 13 (blocks 2 and 4 pass, 140 of 200 respondents differ by more
  than 0.05, lavaan's default takes about 54 s, the climb needs 25 function calls) and Chapter 10
  ("agree to the last digit").
- EXAMPLE_BAYESIAN_REGRESSION: the rstanarm and loo numbers. No Pareto k is above 0.7 on Windows,
  so the sentence about 1952 drops out.
- EXAMPLE_ZERO_INFLATED: the bootstrap p is .025 (.020 on Linux).
- EXAMPLE_INVERSE_GAUSSIAN: lme4's standard errors (foreign 27.5, against 24.6 on Linux).
- EXAMPLE_GAMMA (rows 4 and 5 of the calibration table), EXAMPLE_CENSORED_QUANTILE_REGRESSION
  (the Peng-Huang column), EXAMPLE_TRUNCATED_REGRESSION (the simulation) and
  EXAMPLE_MEASUREMENT_INVARIANCE (simulateData() gives other data).

### Pages that download their data

- EXAMPLE_MULTINOMIAL_LOGISTIC: with the OPM files up to October 2026 the early-retirement
  equation is quasi-separated: an RRR of 5,527,560 at ages 55 to 59, standard errors near 1e-06.
  Merge the youngest age groups or choose another reference group.
- EXAMPLE_QUANTILE_REGRESSION reads the newest Land Registry file, and some typed words fit only
  one month: "for a little less at the top" (new build at tau = 0.9 is now -£32k), the
  standard-error example (London's differ more than new build's now), "all five are significant",
  "rises only in the top tail" and "a steady rise in pounds becomes a U in percentages". Pin one
  file, or write these from the data.
- EXAMPLE_POLYNOMIAL_REGRESSION: "1958–2026" in the description and the year of "Lan, X., &
  Keeling, R. (2026)" in the references are typed: update them when the 2027 data arrive.
- EXAMPLE_SPATIAL_REGRESSION cites "Eurostat. (2024)" but downloads the data at every render.
- EXAMPLE_PARTIAL_LEAST_SQUARES and EXAMPLE_K_NEAREST_NEIGHBOURS: OpenML's CSV links give 404, so
  the pages now read its ARFF files (`/data/download/<id>/`). A copy of the data in the repository
  would keep them working.

### Packages the pages need now

- EXAMPLE_MISSING_DATA: mice 3.20 or later (the intervals are now `conf.low` and `conf.high`).
  Update mice on the Linux machine before rendering there.
- EXAMPLE_COMPETING_RISKS: ggplot2 4.0 or later (`position_dodge(reverse = TRUE)`).
- EXAMPLE_SEEMINGLY_UNRELATED_REGRESSION and EXAMPLE_PANEL_DATA: ggrepel.

### rwf's copy in `R/code_rwf.R`

Change the copy only when asked.

- EXAMPLE_LDA: the confusion matrices have an empty row and column for class "2". rwf's
  `confusion()` was rewritten on 2026-12-22, so a newer copy should fix it.
  `confusion_matrix_percent()` prints counts with two decimals (146.00).
- EXAMPLE_DECISION_TREE: `call_to_string()` joins the lines of `deparse()` with ", ", so a call
  that spans two lines prints ",," in `$call`. rwf has the same bug (in rwf's `TODO.md`).
- EXAMPLE_HIERARCHICAL_REGRESSION: the diagnostics of `report_regression()` cut the formula off
  after "tenure_track +" (in rwf's `TODO.md`), and the case labels 68, 99 and 30 overlap in the
  Q-Q panel.

### Commented-out code

Delete only after the user's OK.

- EXAMPLE_MULTITRAIT_MULTIMETHOD: 26 commented-out lavaan calls (`inspect()`,
  `parameterEstimates()` and `fitMeasures()`) under the models.
- EXAMPLE_MSTR: the commented-out `startModule(..., fixModule = 3)`.

### Text to check

- EXAMPLE_MULTILEVEL: Hox et al. (2018) and Snijders & Bosker (2012) are in the references but
  not cited.
- EXAMPLE_POWER_SIMULATION: check the numbers of Fritz and MacKinnon (2007), bias-corrected
  bootstrap 462 and joint significance 530, against their Table 3.
- EXAMPLE_MISSING_DATA: sleep is drawn from a normal distribution (mean 6, SD 1.5), so a few
  values pass the "0 to 10" of the table and the axis. One bullet calls listwise deletion fine
  under MCAR at a slope coverage of 0.89.
- EXAMPLE_K_NEAREST_NEIGHBOURS: no output backs "(Weighting the neighbors themselves by their
  distance is another refinement, which helps a little.)".
- EXAMPLE_ARIMAX: "Ljung–Box Q(24)" has 19 df (fitdf = 5), and "little autocorrelation" at
  p = .038 reads softly next to section 6.
- EXAMPLE_SEEMINGLY_UNRELATED_REGRESSION: "the car makers hardly go with them", but GM and GE
  correlate at 0.28.
- EXAMPLE_PROBIT: "The observer SS sees less light than the others" means that SS needs the
  least light.
- EXAMPLE_SUPPORT_VECTOR_REGRESSION: "Each spectrum is smooth, with one hump", but a few spectra
  in the look figure (15.6°, 0.1016 m, 71.3 m/s and 7.2°, 0.1524 m, 71.3 m/s) dip and rise again.
- EXAMPLE_MEASUREMENT_INVARIANCE: the heading "Test for FACTOR VARIANCE COVARIANCE" and its row in
  the fit table lack "INVARIANCE".
- EXAMPLE_ROBUST_REGRESSION: in bad_chart the Bisquare line lies under the MM line (both slopes
  8.17), though the legend lists it.

### Site-wide choices

- Legend titles are capitalized on most pages (30, such as "Native language" and "Fat (%)"),
  next to lowercase axis titles; before the review most of them were lowercase.
- Inline negatives from `formatC()` have a hyphen-minus, typed ones the true minus (−), and
  `f1()`/`f2()` round an exact half to even (8.25 becomes 8.2).
- EXAMPLE_TIRT_SCORING keeps its own theme (`theme_minimal()`, base_size 13) and trait colors
  close to the site's but not the same; its plotly helpers and CSS use them too.

### Pages left out of the review

- EXAMPLE_TIRT has no seed: add `set.seed()`, render it again and check its typed numbers.
- EXAMPLE_MNIST (keras) and EXAMPLE_MSTR (mstR is archived) can't be rendered here, and
  EXAMPLE_SIMULATION_catR doesn't reproduce (snow cluster).
- EXAMPLE_MSTR runs `mst.ex2` and `mst.ex3` but shows neither, though the text says that
  simulation 2 checks the upper path (modules 1 → 3 → 6): show them or drop them. Its two
  `ggplot()` charts need `library(ggplot2)`.
- EXAMPLE_MNIST, EXAMPLE_MSTR and EXAMPLE_SIMULATION_catR still capitalize their axis titles
  ("Predicted", "True theta", "Questions asked"): make them lowercase when the pages run again.

## IPIP pages of the validation site

The 19 pages that use `data/df_escs.rda`.

- `data/prepare_escs.R` has not run on the original files. Harvard Dataverse refuses downloads from
  scripts, so it was tested on copies of the same answers. Download the three files that its header
  names in a browser and run it once: `df_escs.rda` should not change.
- Decide: two pages could be tested on larger samples of other people, VALIDATION_16PF with the data
  of openpsychometrics.org and VALIDATION_IPIPNEO300 with Johnson's. Neither source states a license
  for its data.

## Analyses missing on the validation pages

From a review of all 30 pages on 2026-12-30. The numbers come from test runs, not from the pages.

- The 19 IPIP pages compare women and men without a test of measurement invariance. Of their 364
  scales, 319 have equal loadings for women and men, but only 89 equal intercepts (change in CFI of
  .01 at most). When the items that fail are freed, the difference moves by more than .10 standard
  deviations in 88 scales. All 187 differences above .20 keep their direction, but some change in
  size: Sensitivity on VALIDATION_16PF goes from 1.11 to .47, with 5 of its 10 items freed. Add the
  test to `R/code_ipip.R` and report it under "Women, Men and Age".
- The same pages don't test whether each scale measures one thing, which omega assumes. With one
  factor, 205 of the 364 scales have a CFI below .90, but only 33 an SRMR above .08. Add the fit of
  one factor to the reliability table.
- VALIDATION_RIASEC compares men and women without the test too: 5 of its 6 scales fail it. The
  difference in Enterprising goes from .02 to .22, men higher. VALIDATION_RSE and VALIDATION_DASS
  pass it, but don't show it.
- VALIDATION_BFI44 and VALIDATION_OCEAN show no reliability, no check of the scoring key and no
  confirmatory model. BFI-44: alpha .73 to .84, 43 of 44 items on their own factor. IPIP-50: alpha
  .80 to .89, all 50 items; its alpha and omega are only on VALIDATION_DESCRIPTIVES_OCEAN.
- VALIDATION_NEO_DOMAINS100 has no factor analysis: all 100 items load on their own factor.

## Validation and illustration sites

- Axis titles are capitalized on most validation pages (DASS, HEXACO, IPIPNEO120, RIASEC, RSE,
  VIQT, and some on CARELESS_RESPONDING and LATENT_PROFILES) and on six illustration pages
  (BRAIN_SECTIONS, EU_SALARY, GAPMINDER, GREEK_HOUSING, GREEK_WAGES_PRICES, SEA_ICE), but
  lowercase on the example and cat_irt_eap sites. Decide whether they should follow. Their pages
  would run again, so do it together with the Noto Sans fonts (see Fonts above).
- British spellings that readers see: "Standardised" in figures of VALIDATION_DASS,
  VALIDATION_IPIPNEO120, VALIDATION_RIASEC and VALIDATION_RSE (and in a table caption of DASS and
  a figure title of RIASEC), "organised" in VALIDATION_LATENT_PROFILES, "neighbouring" in the
  summary of VALIDATION_RIASEC, and "coloured", "centre"
  and "labelled" in the alt texts and prose of ten illustration pages (AEGEAN_WARMING,
  ATHENS_HEAT, ATHENS_WATER, BRAIN, BRAIN_NETWORKS, BRAIN_SECTIONS, CHAOS, GREEK_WILDFIRES,
  SEA_LEVEL, WORLD_VOLCANOES). The us-spelling agent finds them; text inside a figure needs its
  page to run again.
