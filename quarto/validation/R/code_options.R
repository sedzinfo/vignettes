options(width=1000)

knitr::opts_chunk$set(
  echo       = TRUE,
  message    = FALSE,
  warning    = FALSE,
  cache      = TRUE
)
# the size, resolution and device of the plots are set for every site in quarto/_shared/_figures.yml

# the plots are drawn in Noto Sans on every machine. ragg draws text in the system's sans font:
# Noto Sans on Linux but Arial on Windows, so a page changed its look with the machine that ran it.
# Both names of the default font now point to the copy in quarto/_shared/fonts (OFL license)
fonts <- paste0(get0("directory", ifnotfound = ""), "../_shared/fonts/NotoSans-")
if (file.exists(paste0(fonts, "Regular.ttf"))) {
  for (family in c("", "sans")) {
    systemfonts::register_font(
      name = family,
      plain = paste0(fonts, "Regular.ttf"),
      bold = paste0(fonts, "Bold.ttf"),
      italic = paste0(fonts, "Italic.ttf"),
      bolditalic = paste0(fonts, "BoldItalic.ttf")
    )
  }
}

