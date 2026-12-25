# TODO

- `toc-depth: 4` on the six `cat_irt_eap/eap_*.Rmd` pages (found 24/12/2026): their headings
  moved down one level in place of `shift-heading-level-by`, but their 17-22 `####` headings stay
  in the table of contents only with it (the sites default to 3). Keep it as an exception to the front matter rule, or let the
  table of contents stop at `###`? Your decision.
- Credits under other headings (found 24/12/2026): AGENTS.md wants others thanked in an
  Acknowledgments section, but most pages credit their data and code under a Sources, Data or
  References heading. Keep them, or rename? Your decision.
- `quarto/_shared/thumbnails.R illustration` (found 24/12/2026, twice): it stops at
  `ILLUSTRATION_CLIMATE_HIGHCHARTER` with "Chromote: timed out waiting for response to command
  Runtime.evaluate", so the pages after it get no new thumbnails. The page loads only
  `highcharts-12.6.2` and `highchart-binding-12.6.0`, as before the old libraries were deleted.
  Until it is fixed, make thumbnails one page at a time:
  `Rscript quarto/_shared/thumbnails.R illustration ILLUSTRATION_COLOR_CHART`.
- `site_pages()` in `render.R` does not start with a verb, as the naming rule of AGENTS.md wants
  (found 25/12/2026). Rename it to `list_site_pages()`? Your decision.
