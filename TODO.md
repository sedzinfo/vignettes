# TODO

- The thumbnails of the illustration site were made before its pages last changed (found
  25/12/2026): 11 of the 45 now come out in another size, and most of the others differ a little.
  `Rscript quarto/_shared/thumbnails.R illustration` makes them all again (about 5 minutes); then
  render the site, so that `docs/` gets them.
- `ILLUSTRATION_CLIMATE_HIGHCHARTER` (found 25/12/2026): in headless Chrome the animated spider
  plot takes 35 to 50 s instead of the 16 s it is set to. Each of its 147 steps calls `e.update()`
  and `e.chart.setTitle()`, which both redraw the chart with animation; a step takes about 0.19 s,
  but the steps come every 0.11 s. Check it in a browser, on a phone too. If it lags there, redraw
  once per step without animation: `e.update({...}, false)`,
  `e.chart.setTitle({...}, null, false)`, then `e.chart.redraw(false)`. Changing the page makes
  the next render run its R code again.
