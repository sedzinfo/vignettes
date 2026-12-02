# Styling: the R code of the Illustrations pages

The pages of `quarto/illustration/` (the "data stories" site) are being rewritten one page at a time in the compact style of the hand-written code in rwf. Each page keeps the same output; only the code changes. These notes hold the rules, how a page is checked, and where the work stands.

## Code style

- **Compact spacing.** No spaces around `<-`, `=` or operators, none after commas, none between `if`/`for` and the bracket: `x<-f(a,b=1)`, `if(n>0)`, `for(k in names(x))`.
- **Base R for the data.** Subsetting, `aggregate()`, `merge()`, `tapply()`, `ave()`, `split()` with `lapply()`, `order()`, `rbind()`. No dplyr or tidyr verbs (equivalents below).
- **No named functions inside functions.** A helper is a function of its own, at the top level of a chunk. Anonymous functions are fine: in `lapply()`, `sapply()` and `vapply()`, as `tryCatch()` handlers, and as callbacks such as `done=function(r) ...`.
- **snake_case names**, helpers named for what they do: `get_contrast_color()`, `count_sorted()`, `distance_km()`.
- **An explicit `return()`** at the end of every named function: `result<-...` then `return(result)`, or `return(x)` when the function returns a variable as it is.
- **Lines of at most 100 characters, one statement to a line** (no `;`). `#| fig-alt` lines may be longer.
- **Continued lines** line up under their opening bracket. After an argument that spans several lines, the next argument starts a new line, unless it is short and the last (`quiet=TRUE)`). A `data.frame()` made for a table gets one column to a line.
- **Long strings** are cut into `paste0()` pieces only when their line would be too long. Text is cut after a full stop or semicolon where possible; a web address is cut before its `?` or at a `/`.
- **An expression that repeats is named once**: `from_now<-xy_now[seq(1,nrow(xy_now),by=2),]`.
- **Comments** are lower case and say what a step is for. A comment of several lines is wrapped as one paragraph.
- **Chains:** `%>%` for plotly, with the next steps indented by two. ggplot layers end their line with `+`, one layer to a line. No `|>`.
- **One-statement `if` without braces:** the statement goes on the next line, indented by two.
- **The setup chunk** (hidden on the page) in one compact form, followed by the page's own lines:

  ```r
  directory<-""
  if(rstudioapi::isAvailable())
    directory<-paste0(dirname(rstudioapi::getActiveDocumentContext()$path),"/")
  source(paste0(directory,"R/code_options.R"))
  ```

  Every page has it, followed only by the `source()` of the page's own helpers (`R/code_rwf.R`, `R/code_golemworldbank.R`).
- **Code shown to readers but not run** (a plain code block, a chunk with `eval=FALSE`) follows the same style, and stays in step with the code it stands for.
- **Kept as they are:** chunk labels (they name the figure files in `_freeze/`), `#| fig-alt` lines, and code quoted from someone else (efg's script in the colour chart).

From the earthquakes page (the chart shortened):

```r
# the distance in kilometres between two points (longitude and latitude in degrees)
distance_km<-function(lon1,lat1,lon2,lat2) {
  r<-pi/180
  h<-sin((lat2-lat1)*r/2)^2+cos(lat1*r)*cos(lat2*r)*sin((lon2-lon1)*r/2)^2
  result<-12742*asin(sqrt(h))
  return(result)
}
```

```r
plot_ly(bars,x=~deaths,y=~name,type="bar",orientation="h",
        marker=list(color=ifelse(bars$deaths==max(bars$deaths),red,gray)),text=~number(deaths),
        textposition="outside",cliponaxis=FALSE,showlegend=FALSE) %>%
  chart(paste0("Deaths in earthquakes since ",since,", 10 countries"),
        "NCEI Significant Earthquake Database. Deaths as recorded, in the country that NCEI names.",
        x_axis=list(range=c(0,1.3*max(bars$deaths)),showgrid=FALSE),note_y=-0.1)
```

## Charts

- **plotly as a rule**, because these are web pages. A static ggplot chart becomes a plotly chart when its page is restyled.
- **Kept as they are:**
  - animations saved as GIF with gganimate, such as Gapminder, together with the static steps that build them;
  - the colour chart, whose subject is base graphics;
  - the illusions, which are grid drawings;
  - the highcharter page, whose subject is highcharter.
- **The `chart()` helper** of each page sets the title, puts the source as a note under the chart, and applies the common layout. A ggplot subtitle goes into the title or the note.
- **Panels** (`facet_wrap`) become `subplot()`. Each panel's title is an annotation placed from the domains in `plotly_build(p)$x$layout`.
- **Colour classes** on a map or calendar are a `colorscale` of steps with `zmin`/`zmax`, and a colour bar shows the class names (see the earthquake country map).
- **Overlapping labels** are left out, as ggplot's `check_overlap` did. The point keeps its colour and its hover text.
- **A hover text for many points** is set with `style(hovertemplate=...)`: given to `plot_ly()`, plotly repeats it for every point (the decomposition of AIRPORT_WEATHER shrank from 3.1 MB to 0.8 MB). Pass the data as a data frame with formulas (`x=~date`), not as vectors, which plotly keeps a second copy of.
- **No knitr cache on any page:** `R/code_options.R` sets `cache = FALSE` for the whole site, and no page or chunk sets it again. The site keeps what was rendered in `_freeze/`; and when some chunks come from the cache and one runs again, the new chart can get the same id as a cached one, and then it does not draw.
- **A package that is no longer used** comes out of `library()`, out of the install comment, and out of the footer (`*Rendered with R ... · plotly · sf*`).
- **The PNG of a converted chart** stays in `_freeze/<page>/figure-html/` after the render, because Quarto does not remove it. Delete it once the freeze no longer refers to it.

## dplyr to base R

| dplyr | base R | watch |
| --- | --- | --- |
| `filter(x,cond)` | `x[which(cond),]` | `filter()` drops rows where the condition is `NA`, and so does `which()` |
| `arrange(x,desc(v))` | `x[order(-x$v),]` | both keep ties in their order |
| `count(x,v,sort=TRUE)` | `table()` or `unique()`, then `order(-n,v,method="radix")` | dplyr sorts text in the C locale (capitals first), and so does `method="radix"`; `sort()` and `factor()` follow the system locale |
| `group_by()` + `summarise()` | `aggregate(y~g,data,FUN,na.action=na.pass)`, or `split()` + `lapply()` + `do.call(rbind,...)` | `aggregate()` drops `NA` values (hence `na.pass`) and `NA` groups; `split(x,addNA(factor(g),ifany=TRUE))` keeps them |
| `slice_max(v,n=1,with_ties=FALSE)` | `x[which.max(x$v),]` | |
| `group_by()` + `mutate()` | `ave(x$v,x$g,FUN=mean)` | |
| `inner_join()` | `merge()` | `merge()` sorts by the key |
| `right_join()` + `coalesce(n,0L)` | `table(factor(x,levels=all_values))` | dplyr puts the rows without a match last |
| `distinct(x,a,b)` | `unique(x[,c("a","b")])` | |
| `n_distinct(v)` | `length(unique(v))` | |
| `case_when()` | `result<-rep(other,n)`, then `result[cond]<-value` | |
| `bind_rows(pages)` | add each page's missing columns as `NA`, then `do.call(rbind,pages)` | |
| `summarise(across(all_of(cols),sum))` | `aggregate(x[cols],list(group=x$group),sum)` | |

After reordering rows, set `rownames(x)<-NULL`: dplyr numbers the rows again, and `kable()` would otherwise print the old row names. `summarise()` returns a tibble but base R returns a data frame, so `x[,"a"]` gives a vector.

## Checking a page

The new code must give the same page as the old one:

1. Knit both versions, main's and the new one, with the same settings and at the same time, because the data are downloaded when a page is knitted.
2. Compare the output without the code:
   - the text, with its inline numbers;
   - the printed tables;
   - the JSON of each plotly chart;
   - each static figure, pixel by pixel (GIFs frame by frame).
3. Only intended differences may remain: a chart converted to plotly, the footer, or a name changed on purpose. Look at each converted chart in the browser.

Some published freezes are older than `_shared/_figures.yml` and have other figure sizes. That is why both versions are knitted again rather than compared with the freeze.

## Workflow

- The work happens in a worktree, `~/GitHub/vignettes-worktrees/personal-style` (branch `personal-style`).
- Render with `QUARTO_PATH=/usr/lib/rstudio/resources/app/bin/quarto/bin/quarto Rscript render.R illustration --no-browser`.
- Once a page passes its check and renders, copy its `.Rmd` and `_freeze/<page>/` into `quarto/illustration/` here. First check that the files here have no changes of their own.
- Commits and pushes are made by hand.

## Pages

Done, checked and copied here:

- [x] COLOR_CHART: helpers in snake_case (`SetTextContrastColor` is now `get_contrast_color`); the table header `TextContrastColor` is now `contrast_colors`
- [x] GAPMINDER
- [x] GREEK_DEBT
- [x] GREEK_ECONOMY
- [x] GREEK_INVESTMENT: fixed `at()`, which compared a vector of years with `==`, so the average FDI of 2021–2025 used 2021 only (3.0%, now 3.2%)
- [x] GREEK_WORKFORCE
- [x] GREEK_POPULATION
- [x] GREEK_EMIGRATION
- [x] GREEK_TOURISM
- [x] AI_LAYOFFS
- [x] NATURAL_DISASTERS: no dplyr or ggplot2 left
- [x] WORLD_EARTHQUAKES: the yearly counts are a plotly chart of three panels
- [x] WORLD_VOLCANOES: the decade chart and the deaths timeline are plotly
- [x] WORLD_TSUNAMIS: NOAA's pages arrive in the order in which they finish and are now put in page order, so the map draws its points in the same order on every render
- [x] WORLD_WILDFIRES: the trend chart (eight panels, one y scale for all, as before) and the season calendar are plotly; the calendar's title is shorter and its subtitle is now the legend's title; the panels show the change with a minus sign (−) where the ggplot font needed a dash (–)

- [x] FERTILITY, EURO_CRISIS, GREECE_SINCE_2000: dplyr and tidyr gone; output identical (these read local data files); the reader's "another country" snippet of GREECE_SINCE_2000 is base R too
- [x] GREEK_HOUSING, EU_SALARY: dplyr and tidyr gone, the GIFs stay ggplot; output identical, GIFs frame by frame. `eu_salary_race.gif` (tracked, linked directly) has two more years of Eurostat data than the committed one
- [x] GREEK_WAGES_PRICES: charts and GIFs identical; the first table now prints as a data frame (dplyr's `group_by()` had made it a tibble), with the same values
- [x] CLIMATE_HIGHCHARTER: highcharter kept; dplyr, tidyr, reshape, stringr and lubridate replaced by base R; output identical
- [x] ILLUSIONS: only the setup chunk; the drawings are quoted code ("not written by me") and stay as they are
- [x] SEA_ICE: the time series is plotly; the two maps stay ggplot (see **Maps** below)
- [x] SEA_ICE_TEMP: base R instead of dplyr and tidyr, unused packages out (dplyr, tidyr, lubridate, reshape, rnoaa); the two GIFs stay ggplot. The spiral's data were checked object by object, and both GIFs frame by frame. A full render takes about 3 minutes here, not the 1–2 hours the page mentions
- [x] AIRPORT_WEATHER: base R (plyr, dplyr and lubridate gone) and plotly (ggplot2 and ggfortify gone). The daily band is a bar for each day, from its lowest to its highest temperature, coloured by the highest; the monthly band shows the highest temperatures as coloured points; the heatmaps keep a value in each cell; "All four together" and the decomposition are stacked plotly panels. The page could not run since early October because of `plot_multiplot()` (fixed, see below), and now no longer uses it
- [x] WORLD_FLOODS: no dplyr or ggplot2 left; text, tables and the two plotly charts identical; the deaths panels, the season calendar and the yearly counts are plotly (two years that tie for the most both stay red, as before); a comment that said 10,000 km² now says 25,000, as the code does
- [x] WORLD_TORNADOES: no dplyr or ggplot2 left; text, five tables and the three plotly charts identical; the calendar of the divisions, the hours of the day, the deaths of each year and the four trend panels are plotly; six variables that the page computed but never used are gone (`strong_states`, `deadliest_day`, `deadliest_rating`, `unrated_modern`, `canada_provinces`, `estimated`)
- [x] ATHENS_HEAT: no dplyr or ggplot2 left; text and all tables identical; the seven charts (stripes, the station against ERA5-Land, hot days, tropical nights, the calendar of every day, the season curves and the heatwaves) are plotly; three functions that were defined inside other functions are now top-level (`reported`, `day_number`, `month_word`)
- [x] GREEK_WILDFIRES: no dplyr or ggplot2 left; text, both tables and the three plotly charts identical; the season calendar is plotly, a cell for each day coloured by its class of heat, with the megawatts in the hover text; the two maps are plotly too (see **Maps** below)

Then, for all pages (27 November):

- [x] The same setup chunk on every page, and the knitr cache off for the whole site in `R/code_options.R`: the cache lines of the pages are gone, and so is the `cache=TRUE` of GAPMINDER's animation. The 23 pages whose setup chunk changed were rendered again: their text, tables, charts and figures are identical to before, apart from plotly's random ids. WORLD_TSUNAMIS's freeze now shows the page's own code: the one committed came from a render that read the page before its last change, although its hash was right.

**Maps** (decided 27 November: plotly when that is not hard and looks good):

- GREEK_WILDFIRES: both maps are plotly. The outlines are simplified to 200 metres (Greece) and 50 metres (Attica), less than a pixel, which takes the fires from 419,744 points to about 16,000; hovering over a fire shows its place, date and area; `place_labels()` puts the names of the largest fires where they do not cover each other, which ggrepel did before. The page is 1.4 MB, and no longer needs the two PNGs (560 KB).
- SEA_ICE: the twelve polar panels stay ggplot. As plotly they would put megabytes of coordinates in the page.

Fixed along the way: `plot_multiplot()` called `viewport()` and `grid.layout()` without `grid::`. Inside the rwf package that works (the package imports them), but in the copies of `R/code_rwf.R` that the pages source it stops the page. Fixed in rwf (`working_functions/FUNCTIONS_PLOT.R` and `rwf/R/FUNCTIONS_PLOT.R`, committed there as 8a18660) and in the four copies here (illustration, example, validation, cat_irt_eap). EXAMPLE_GENERALIZED, EXAMPLE_LDA and VALIDATION_DESCRIPTIVES_OCEAN use it too and would have stopped the same way when run again.

## New pages (28 November 2026)

Seven new data stories, written in the style above (base R, plotly, the shared setup chunk, a `chart()` helper, lines of at most 100 characters), each with its card, navbar entry and thumbnail. Every number in their text is computed from the data, and the sentences that compare numbers choose their words from them, so a new render cannot make them wrong.

- [x] GREEK_ELECTRICITY, "From Lignite to Sunshine": Eurostat nrg_bal_peh (production by fuel every year since 1990), nrg_cb_pem (every month), nrg_ind_ren (share of renewables; its newest year is provisional, so the EU ranking uses the last final year), nrg_pc_204 (household prices), nrg_cb_e (imports and exports). The six fuel colours were checked for colour blindness.
- [x] GREEK_EXCESS_DEATHS, "How Many More Died?": Eurostat demo_r_mwk_ts, demo_r_mwk_10 and demo_mexrt; the temperatures of Athens from ERA5-Land through Open-Meteo. The expected deaths come from a quasi-Poisson model of 2015–2019 with a yearly trend. Since 2024 the deaths are below that model but about level with 2016–2019, and the page says both.
- [x] SEA_LEVEL, "Is the Sea Rising at Piraeus?": the PSMSL tide gauges of Greece and NOAA's satellite record. The Piraeus record has gaps and doubtful years in 1989–1999 (1990 is flagged), so the recent rise is measured from 2000: from 1993 it would read 4.6 mm a year instead of 3.3, because 1993 was an unusually low year.
- [x] OLIVE_OIL, "Why Did Olive Oil Get So Expensive?": the European Commission's agri-food data portal (weekly prices at the markets and yearly harvests) and Eurostat prc_hicp_midx for the shops. Eurostat's index of olive oil stops in December 2025: its new classification (COICOP 2018) no longer has olive oil on its own.
- [x] GREEK_ROADS, "Are Greek Roads Getting Safer?": Eurostat tran_sf_roadus, tran_sf_roadve and tran_r_acci. Greece reports most motorcyclists killed as "motorcycles not specified"; the vehicle codes do not overlap and add up to the total.
- [x] PISA, "Who Learns Most at 15?" (Europe and the world): the students of every round, 2000–2022, from the learningtower package (version 2.0.0, a download of 2 to 10 MB a round), and Eurostat sdg_04_40 for 2025.
  - learningtower keeps the first plausible value of each student and the final weight, so the weighted means differ from the OECD's published ones by a point or two (checked against the 2022 means of 28 countries: at most 2.3, 0.6 on average).
  - Each subject is compared over time from its first round as the main subject (reading 2000, mathematics 2003, science 2006), and three results the OECD does not compare over time are left out of the trends: the Netherlands 2000 (sample), Austria 2009 (opposition to the test) and Spain 2018 (how the test was run). learningtower codes Romania 2000 as ROM and has no Cyprus; Luxembourg did not take part in 2022.
  - The EU line of the trend chart is the average of the 21 other EU countries with comparable results in every round since 2006.
  - **PISA 2025** came out on 8 September 2026, after learningtower 2.0.0 (August 2026), so the scores stop at 2022 and only the shares below level 2 reach 2025 (from Eurostat). When learningtower adds 2025, add it to `rounds`; questions 3 and 4 (the fall of 2018–2022) then need their text checked.
  - Eurostat's sdg_04_40 now has 2025, so GREEK_WORKFORCE, frozen with 2022, will show 2025 when it is rendered again.
- [x] SATELLITES, "The Crowded Sky" (Europe and the world): CelesTrak's orbits of the active satellites (GP data, CSV) and its satellite catalogue (SATCAT, for the owner and the launch date). Two 3D globes (every satellite; Greece's satellites with their orbits), height against tilt, launches by year and a treemap of the owners.
  - **CelesTrak's usage policy:** download the orbits at most once per update (every 2 hours) and the catalogue once or twice a day; it blocks clients that download more often (HTTP 403). The page keeps its downloads in `tools::R_user_dir("illustration","cache")` (`~/.cache/R/illustration`) and downloads again only when the copy is older than 2 hours (orbits) or 12 hours (catalogue). A render within 2 hours of the last one therefore shows the same moment. The moment of the page is when the orbits were downloaded.
  - The positions come from the orbital elements with Kepler's equation and the secular J2 terms (no drag, no short-period terms): good to some tens of kilometres for elements a day or two old, which is enough for the picture. Half the element sets are under 15 hours old; 94 of 16,931 were over 3 days old on 28 November.
  - "Working" is CelesTrak's active list: status + (operational), P, B, S or X. Greece's satellites are those whose SATCAT owner is GREC (24) or GRSA (Hellas Sat 4, shared with Saudi Arabia); there were 25, not the 10 a search by name finds (the FOREST satellites of the Hellenic Fire System, two ICEYE radar satellites and others). The constellations are found by name: STARLINK, ONEWEB, KUIPER, and QIANFAN with HULIANWANG DIGUI (Guowang; the HULIANWANG JISHU SHIYAN test satellites count as other).
  - The six group colours: blue, #1b9e77, #c47f17, #e377c2, gray and red. The first purple (#7b5ea7) was too close to the blue for colour-blind readers, and the first teal (#2a9d8f) was too close to it even with normal colour vision.
  - On a phone, plotly scales a 3D scene to the chart's height, so the globes were cut at the sides; since 29 November `_shared/_mobile.html` makes a 3D chart on a phone shorter, and they are whole.

The pages that download from servers that sometimes refuse a connection (SEA_LEVEL, OLIVE_OIL, PISA) try again a few times. All seven end with the "Rendered with R" line, like 18 of the 30 older pages.

## Inside the Human Brain (29 November 2026)

- [x] BRAIN, "Inside the Human Brain" (Graphics): a brain in 3D like Plotly's Dash app [MRI Reconstruction](https://brain-viewer.plotly.app/), with its anatomy added. FreeSurfer's fsaverage5 surfaces (pial, white, midthickness, sphere) come from ggseg.meshes, the inflated surface and two atlases from ggseg.formats (`dk()`, `tracula()`), both on CRAN under MIT; geometry draws the convex hulls. The structures under the cortex and the ventricles come from FreeSurfer's segmentation of fsaverage, `aseg.mgz` (365 KB), downloaded once from the test-data server of fsbrain (`rcmd.org/projects/nitestdata/subjects_dir/fsaverage/mri/aseg.mgz`), kept in `~/.cache/R/illustration` and checked by its md5 (b4a8f385370e5c831cdbe2f2a00d2d51); freesurferformats reads it and misc3d's marching cubes trace each label (blurred by 0.8 mm first, simplified into cubes of 2 or 3 mm).
  - **Frames.** ggseg.meshes keeps the surfaces turned a quarter round (its x runs from the back to the front): the page uses x = -y, y = x, as ggseg3d does, but not ggseg3d's shift of each hemisphere off the midline; the result is FreeSurfer's surface frame, the same as the volume's (`mghheader.vox2ras.tkreg`): 74% of the midthickness points fall in cubes labelled cortex, and no move of up to 2 mm does better. The inflated hemispheres of ggseg.formats are each centred on x = 0 and have to be moved apart. The TRACULA centre lines are mirrored in x and are laid where most of their points fall in white matter or deep structures: 14.5 mm back, 10 mm up, 0.5 mm right (89% of the points, against 50% unmoved).
  - **The first version (commit 67e798e) used ggseg.formats' `aseg()` meshes**: they lie about 24.5 mm further forward and 11.5 mm lower than the cortex, and the page placed them by laying their corpus callosum on the top edge of the medial wall, which in fact lies 2.8 mm above it, so they stood about 2.5 mm too high and the tracts (fitted on them) about 6 mm off (71% of their points in white matter). Those meshes also draw the corpus callosum as five separate blobs and have no ventricles; the volume fixes all three. ggseg3d's own glass brain corrects neither shift. None of the ggseg atlases (aseg, ggsegHO's ho_sub and ho2_sub, ggsegFreeSurfer's sets) has the ventricles in 3D.
  - **Size.** plotly for R writes its JSON with `digits = 50`, so -38.7 goes out as -38.700000000000003: the meshes are drawn in tenths of a mm as whole numbers (the axes are hidden). `finish_3d()` builds each 3D chart and drops `x$attrs`, the second copy of every vector (the points and the triangles of a mesh cannot share one data frame for formulas); it also sets the colour of each mesh, which plotly for R leaves out (it puts a colour scale in its place). The page is 3.6 MB (1.1 MB compressed), the largest of the site.
  - **Licence.** FreeSurfer's data come under the FreeSurfer Software License (Part B, 1(b)–(d)): copies must carry its terms, prefaced by its "All or portions of this licensed product..." sentence, keep attributions and be marked as modified. The page's Acknowledgements say so and hold Part B, word for word, in a closed box.
  - **Drawing.** The cortex is 70 traces, one for each region of each hemisphere, so that the pointer can name the region through `%{meta}`. The glass is the fourth icosahedral level of fsaverage5 (its first 2,562 points, with the triangles of their convex hull on the sphere). The structures under the cortex are simplified by gathering their points into cubes of 1.5, 2.5 or 4 mm, by volume.
  - **Measures.** The depth is the distance under the convex hull of each hemisphere (a hull around both hemispheres put their whole inner surfaces deep). The thickness is the distance from the pial to the white surface at the same point; the regions follow the published pattern (pericalcarine cortex thinnest at 1.8 mm, temporal pole thickest at 4.5 mm).
  - The colours of the lobes, the structures, the ventricles and the groups of tracts were checked for colour blindness: every pair at least 11 apart (CIEDE2000) for deutan, protan and tritan vision. The hippocampus and the cerebellum come close (11.5 for deutans) but do not touch.
  - **Hover in 3D cannot be tested on this machine**: neither headless Chrome nor Chrome under Xvfb (SwiftShader) picks anything in a 3D scene, not even one large scatter3d marker. The texts were checked by drawing each trace's label with `Plotly.Fx.loneHover()`.
- [x] `_shared/_mobile.html`: on a screen narrower than 600 px a 3D chart gets shorter, its plot about as tall as it is wide, because plotly fits a 3D scene to the height of the plot and cut it at the sides; a scene that left room for a legend on its right takes the whole width once the legend has gone under the chart. The globes of SATELLITES are whole on a phone now.

## The Brain's Seven Networks (30 November 2026)

- [ ] BRAIN_NETWORKS, "The Brain's Seven Networks" (Graphics): the 7 and 17 resting-state networks of Yeo et al. (2011) on the fsaverage5 cortex of BRAIN, with its frame, helpers (`chart()`, `add_mesh()`, `finish_3d()`, the view buttons) and FreeSurfer licence box. Written on Windows in the main checkout, not in the worktree, and rendered there with `Rscript render.R illustration --no-browser`; not committed. Unticked until it has been checked.
  - **Data.** Six files of the CBIG repository (ThomasYeoLab/CBIG, MIT licence), `stable_projects/brain_parcellation/Yeo2011_fcMRI_clustering/1000subjects_reference/`, downloaded from raw.githubusercontent.com at fixed commits: `1000subjects_clusters007_ref.mat`, `1000subjects_clusters017_ref.mat`, `lh.1000subjects.snr.nii.gz` and `rh.1000subjects.snr.nii.gz` at ef8e1fe (14 October 2016), `7NetworksOrderedNames.csv` and `17NetworksOrderedNames.csv` at 703454d (23 March 2021). 0.58 MB in all, kept in `~/.cache/R/illustration` as `yeo2011_*` and checked by md5. The project's README says the `.mat` files are on fsaverage5. R.matlab (CRAN) reads them: `lh.labels` and `rh.labels` (0 to 7, or 0 to 17; 0 is the medial wall), `lh.s` and `rh.s` (the silhouettes), `colors` (Yeo's colours; the first row is "none") and `mtc` (7 × 1,175, the mean connectivity profile of each cluster). The SNR files are NIfTI-1 files of 18 × 1 × 569 = 10,242 4-byte floats, read with base R rather than a NIfTI package. fsbrain's test-data server has no Yeo files (404).
  - **Fit.** No change of frame: the labels are in the vertex order of fsaverage5, the same as ggseg.meshes. 99.9% of the points that the Desikan-Killiany atlas puts in the cortex have a network, and 85% of its medial wall (no region, or "corpus callosum") has none.
  - **The 7 and the 17 are two separate clusterings**, not one cut out of the other: 9 of the 17 lie for 90% or more inside one of the 7, and 14% of the cortex belongs to a network of the 17 that lies mostly in another network of the 7. The 3D chart is cut into 102 pieces, one for each pair (network of 7, network of 17) on each hemisphere, so that one button recolours it either way (`method = "update"`, which also hides the legend for the 17); a second button switches it between the folded and the inflated surface (`restyle` of x, y and z).
  - **Pieces.** The connected parts of each network on the mesh (points joined by a side of a triangle, both in the network), by label propagation with pointer jumping in base R. Pieces under 1 cm², specks along the borders, are not counted. The visual and the somatomotor networks are one piece on each side; the control network has 8 on the left and 7 on the right, the default network 5 and 6.
  - **Measures.** Areas halfway through the cortex, as on BRAIN. The silhouettes are averaged by area; a point lies at a border when a side of one of its triangles joins it to another network (23% of the area): 0.13 there against 0.47 inside. The limbic network has an SNR of 31 on average against 66 to 78 for the others; the page says that it lies next to the sinuses and the ear canals. "How alike" is the correlation between the rows of `mtc`.
  - **Colours.** Yeo's, from the file, but with the violet of the salience / ventral attention network lighter (#BB62FF for #C43AFA, 6.3 apart) and the medial wall #cdcdcd rather than BRAIN's #d9d9d9. With Yeo's own colours, somatomotor and ventral attention were 9.7 apart for deutans and 10.6 for protans, and the limbic network and the medial wall 10.0 for tritans; now every pair is at least 11.5 apart (CIEDE2000) for deutan, protan and tritan vision. The violet and the grey are the smallest changes that reach this (a search over hue, chroma and lightness). The 17 colours are Yeo's and were not checked: 17 colours cannot all be told apart, and the pointer names each network.
  - **Hover in 3D** was not tested, as on BRAIN.
  - Its card in `index.qmd`, its entry in the navbar (Graphics) and in the description of the site in `_quarto.yml`, and chart 1 for its thumbnail in `_shared/thumbnails.R`.

## The Butterfly Effect (2 December 2026)

- [ ] CHAOS, "The Butterfly Effect: Chaos in Two Simple Machines" (Graphics): nothing is downloaded. One Runge–Kutta step (RK4) in base R moves many copies of a machine at once, one copy to a row of a matrix. Unticked until it has been checked.
  - **Lorenz system** (σ = 10, ρ = 28, β = 8/3), steps of 0.005 time units, every run from x = y = z = 1 moved on for 20 time units. The 3D path (100 time units) is one scatter3d line coloured by wing through a two-step colour scale; the two centres of the wings are its legend. Drawn in whole hundredths (plotly for R writes other numbers with 17 digits), and `attrs` dropped. λ by Benettin's method over 500 time units: 0.90, a doubling every 0.77 time units.
  - **Decimals of the start**: each of 40 starts along the path is rounded to 1–12 decimals and moved on with the exact one; the average time until they part rises by 2.52 time units a decimal, against ln 10/λ = 2.57. A single start gave 2.95, which is why the page averages.
  - **Double pendulums**: arms of 1 m, 1 kg, g = 9.81, steps of 0.001 s, states kept every 0.01 s. The energy of each pendulum, against its own at the start (the 100 starts differ in energy), stays the same to one part in 10⁸. The spread is the largest distance between the ends of any two lower arms: the wild ones (120°) are 10 cm apart at 5.3 s and 1 m at 7.0 s; the gentle ones (20°) never more than 2.6 mm.
  - **GIF**: ggplot frames drawn with ragg (640 × 356), put by magick on one palette (20 blues, the inks, 24 greys, no dither), one frame every 0.08 s for 18 s, in real time: 2.0 MB. 100 shades made it 2.4 MB; 15 frames a second at 720 px, 4.6 MB.
  - **Colours** checked with the dataviz validator: blue and green (the wings), blue and orange (the two runs), green and orange (gentle and wild). Grey fails as the colour of a series (no chroma). The pendulums are one hue, from light to dark (#84b9f3 to #0e3d7e).
  - **Sources**: the 7 DOIs checked on Crossref; the 1972 talk read in full (AAAS, 29 December 1972): errors of the large patterns double in about three days, and "the hopes for predicting two weeks or more in advance are thus greatly diminished". Zhang et al. (2019), from its abstract: about 10 days today, up to 5 more for a start ten times more precise.
  - Its card in `index.qmd`, its entry in the navbar (Graphics) and in the description of the site in `_quarto.yml`, and chart 1 for its thumbnail in `_shared/thumbnails.R`.
  - **Hover in 3D** not tested, as on BRAIN.

## Where Everything Is Today (2 December 2026)

- [ ] SOLAR_SYSTEM, "Where Everything Is Today: The Solar System in 3D" (Europe and the world, after The Crowded Sky, its sibling). Unticked until it has been checked.
  - **Horizons API** (NASA JPL, no key, 1–2 s an answer): the osculating orbits of today (ELEMENTS, Sun-centred, ecliptic, AU and days) of the 8 planets, 5 dwarf planets, Halley, 67P, Hale–Bopp and the 3 interstellar visitors, and the positions (VECTORS) of the 5 spacecraft from launch to today in 600 steps. The page draws each orbit and places each body from its elements; the Earth from its elements matched Horizons' own position to 7 digits.
  - **Small-Body Database query API**: main belt H < 12 (2,016), Jupiter's Trojans H < 13 (1,558), every object beyond Neptune (8,445; 2002 PD153 has no mean anomaly and is left out). Moved to today with Kepler's equation (Newton's method). The API answers HTTP 500 at times, and was down for all queries on 2 December, so the answers of the speed test that morning were put into the cache by hand.
  - **Cache** (`tools::R_user_dir("illustration", "cache")`): Horizons answers by date, so at most once a day; SBDB after 30 days; 4 tries 10 s apart, then an older copy if there is one.
  - **Dates from paths, not orbits**: Halley's next perihelion is searched hour by hour in its Horizons path around the date of today's orbit (1 August 2061), which gives 28 July 2061; its last perihelion (February 1986) and its aphelion (9 December 2023) likewise, day by day. Voyager 1 passed one light-day (173.1 AU) from the Earth on 19 November 2026 (daily positions of both, 2026–2028) and never comes closer again. Heliopause: Voyager 1 at 121.6 AU, Voyager 2 at 119.1 AU, as in the papers.
  - **Names in 3D** (`label_sides`): on the side away from the Sun as the chart is first seen (the camera's screen directions), two close names split left and right (closest pairs first, each once), and names near the left or right edge turned towards the Sun, or phones cut them. `finish_3d(zooms)` makes the zoom buttons and, at every zoom, hides the names of bodies closer to the Sun than 6% of the distance in view (the inner planets at "Out to Neptune").
  - **Colours** checked with the dataviz validator: the belts blue, orange, green; the spacecraft blue, orange, green, violet, magenta (with magenta next to green it failed for deuteranopes); planets gray, the Sun yellow.
  - **Sources**: the 7 DOIs checked on Crossref; Malhotra (1995) from its abstract on arXiv (predicts the crowds at the 3:2 and 2:1 resonances); MPEC 2025-N12 for 3I/ATLAS; NASA's Pioneer pages for the last signals.
  - Its card in `index.qmd`, its entry in the navbar and in the description of the site in `_quarto.yml`, and chart 1 for its thumbnail in `_shared/thumbnails.R`.
  - **Hover in 3D** not tested, as on BRAIN and CHAOS.
