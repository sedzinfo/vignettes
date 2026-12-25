# TODO

- `quarto/_shared/thumbnails.R illustration` (found 24/12/2026, twice): it stops at
  `ILLUSTRATION_CLIMATE_HIGHCHARTER` with "Chromote: timed out waiting for response to command
  Runtime.evaluate", so the pages after it get no new thumbnails. The page loads only
  `highcharts-12.6.2` and `highchart-binding-12.6.0`, as before the old libraries were deleted.
  Until it is fixed, make thumbnails one page at a time:
  `Rscript quarto/_shared/thumbnails.R illustration ILLUSTRATION_COLOR_CHART`.
