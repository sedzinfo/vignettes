##########################################################################################
# RENDER QUARTO SITES LOCALLY
##########################################################################################
# Renders quarto/<site>/ the same way the GitHub workflow does, but into _preview/<site>/
# (ignored by git) instead of docs/, builds the landing page, and opens it in the browser.
# Rendering also updates quarto/<site>/_freeze/: commit it together with the changed pages,
# so GitHub can publish them without running the R code itself.
#
# From the repo root:
#   Rscript render.R                          # all sites
#   Rscript render.R illustration             # one site (or several, separated by spaces)
#   Rscript render.R illustration --preview   # live preview: re-renders as you save
#   Rscript render.R illustration --publish   # also copy the site into docs/, as the workflow does
#   add --no-browser to skip opening the result
# In RStudio: open this file, set the options below if you want, and click Source.
# In the R console: source("render.R") in the repo root, or from another folder
# source("<path to the repo>/render.R", chdir = TRUE).
#
# A page runs its R code again only when the page itself has changed. After a change to a file
# that pages use, such as R/code_options.R, R/code_rwf.R or _quarto.yml of the site, or
# quarto/_shared/, delete quarto/<site>/_freeze/<page>/ of each page that should change, and
# quarto/<site>/<page>_cache/ if the page has one (its knitr cache keeps the old results of the
# chunks whose code did not change), then render the site.
#
# --publish is for when the GitHub workflow cannot render (GitHub Pages serves docs/ as it is):
# commit docs/ together with the pages and _freeze/, then push. The workflow, when it runs,
# renders the same pages from the same _freeze/ and replaces docs/ with its own copy.
#
# The functions come first; the steps that use them start at ARGUMENTS.
##########################################################################################
sites <- character(0) # empty = all sites; e.g. c("illustration")
preview <- FALSE # TRUE = live preview of one site (quarto preview)
publish <- FALSE # TRUE = also copy the rendered sites into docs/
open_browser <- TRUE
##########################################################################################
# FIND THE REPOSITORY ROOT
##########################################################################################
#' @title Find the repository root
#' @description Returns the folder of this script when RStudio runs it, and the working
#'   directory otherwise.
#' @details Source in RStudio leaves the working directory as it is, so the folder comes from
#'   the file in the editor, when that folder has quarto/ in it: the folder of this script.
#' @return path of the repository root
#' @importFrom rstudioapi isAvailable getSourceEditorContext
#' @noRd
#' @examples
#' root <- find_root()
find_root <- function() {
  root <- normalizePath(".")
  in_rstudio <- interactive() && requireNamespace("rstudioapi", quietly = TRUE) &&
    rstudioapi::isAvailable()
  if (in_rstudio) {
    # NULL when no file is open in the editor
    editor_path <- tryCatch(rstudioapi::getSourceEditorContext()$path, error = function(e) NULL)
    editor_dir <- if (length(editor_path) == 1 && nzchar(editor_path)) dirname(editor_path) else ""
    if (nzchar(editor_dir) && dir.exists(file.path(editor_dir, "quarto"))) {
      root <- normalizePath(editor_dir)
    }
  }
  return(root)
}
##########################################################################################
# FIND QUARTO
##########################################################################################
#' @title Find Quarto
#' @description Returns the path of Quarto: QUARTO_PATH when it is set, otherwise the newest copy
#'   on the PATH, in RStudio, in Positron or in the usual install folders.
#' @details GitHub renders the sites with the newest release of Quarto, so the newest copy here
#'   comes closest to it. RStudio and Positron each bring a copy of their own, of different
#'   versions. Copies of the same version are taken in the order of the list.
#' @return path of Quarto
#' @noRd
#' @examples
#' quarto <- find_quarto()
find_quarto <- function() {
  quarto_path <- Sys.getenv("QUARTO_PATH")
  if (nzchar(quarto_path) && file.exists(quarto_path)) {
    return(normalizePath(quarto_path))
  }
  rstudio_pandoc <- Sys.getenv("RSTUDIO_PANDOC")
  candidates <- c(
    Sys.which("quarto"),
    if (nzchar(rstudio_pandoc)) file.path(dirname(rstudio_pandoc), c("quarto.exe", "quarto")),
    "C:/Program Files/Quarto/bin/quarto.exe",
    "C:/Program Files/RStudio/resources/app/bin/quarto/bin/quarto.exe",
    file.path(Sys.getenv("LOCALAPPDATA"), "Programs/Positron/resources/app/quarto/bin/quarto.exe"),
    "/Applications/RStudio.app/Contents/Resources/app/quarto/bin/quarto",
    "/usr/local/bin/quarto",
    "/opt/quarto/bin/quarto"
  )
  # normalizePath() makes one path of the short and long forms that Windows gives a file
  found <- unique(normalizePath(candidates[nzchar(candidates) & file.exists(candidates)]))
  if (!length(found)) {
    stop("Quarto not found. Install it from https://quarto.org or set QUARTO_PATH.")
  }
  # the version of each copy, such as "1.11.9"; NA for a copy that does not tell it
  versions <- vapply(found, function(path) {
    version <- suppressWarnings(tryCatch(
      system2(path, "--version", stdout = TRUE, stderr = FALSE),
      error = function(e) character(0)
    ))
    return(if (length(version)) version[1] else NA_character_)
  }, character(1))
  quarto <- found[order(numeric_version(versions, strict = FALSE), decreasing = TRUE)][1]
  return(quarto)
}
##########################################################################################
# FIND PYTHON
##########################################################################################
#' @title Find Python
#' @description Returns the path of the first Python on the PATH that runs, or NA when there is
#'   none.
#' @details On Windows python3, and python when no Python is installed, are often the Microsoft
#'   Store placeholder, which only asks to install Python: py and python come first, and a
#'   candidate counts only when \code{--version} works.
#' @return path of Python, or NA when there is none
#' @noRd
#' @examples
#' python <- find_python()
find_python <- function() {
  commands <- c("python3", "python")
  if (.Platform$OS.type == "windows") commands <- c("py", "python", "python3")
  candidates <- Sys.which(commands)
  for (candidate in candidates[nzchar(candidates)]) {
    status <- suppressWarnings(tryCatch(
      system2(candidate, "--version", stdout = FALSE, stderr = FALSE),
      error = function(e) 1L
    ))
    if (status == 0) {
      return(candidate)
    }
  }
  return(NA_character_)
}
##########################################################################################
# RUN A SCRIPT OF .GITHUB/SCRIPTS
##########################################################################################
#' @title Run a script of .github/scripts
#' @description Runs a Python script of .github/scripts/ from the repository root, with
#'   environment variables that are set for the script alone.
#' @param script file name of the script, such as \code{"build_index.py"}
#' @param root path of the repository root
#' @param python path of Python, from \code{find_python()}
#' @param env named character vector of environment variables, such as
#'   \code{c(SITES = "illustration")}
#' @param ... further arguments to \code{system2()}, such as \code{stdout = TRUE}
#' @return exit status of the script, or the lines it printed when \code{stdout = TRUE}
#' @importFrom stats setNames
#' @noRd
#' @examples
#' status <- run_python(
#'   script = "build_index.py", root = root, python = python,
#'   env = c(DOCS_DIR = file.path(root, "_preview"))
#' )
run_python <- function(script, root, python, env = character(0), ...) {
  owd <- setwd(root)
  on.exit(setwd(owd))
  if (length(env)) {
    old <- stats::setNames(Sys.getenv(names(env), unset = NA), names(env))
    do.call(Sys.setenv, as.list(env))
    on.exit(
      {
        Sys.unsetenv(names(old)[is.na(old)])
        if (any(!is.na(old))) do.call(Sys.setenv, as.list(old[!is.na(old)]))
      },
      add = TRUE
    )
  }
  result <- system2(python, shQuote(file.path(root, ".github", "scripts", script)), ...)
  return(result)
}
##########################################################################################
# LIST THE PAGES OF A SITE
##########################################################################################
#' @title List the pages of a site
#' @description Lists the files of a site that Quarto renders: its .Rmd and .qmd files.
#' @param site_dir path of the site, quarto/<site>
#' @return paths of the pages
#' @noRd
#' @examples
#' pages <- list_site_pages(site_dir = file.path(root, "quarto", "illustration"))
list_site_pages <- function(site_dir) {
  pages <- list.files(site_dir, pattern = "\\.(rmd|qmd)$", ignore.case = TRUE, full.names = TRUE)
  return(pages)
}
##########################################################################################
# RENDER A SITE
##########################################################################################
#' @title Render a site
#' @description Renders a site with Quarto into its _site/ folder.
#' @param site_dir path of the site, quarto/<site>
#' @param quarto path of Quarto, from \code{find_quarto()}
#' @return exit status of Quarto, 0 when the site rendered
#' @noRd
#' @examples
#' status <- render_site(site_dir = file.path(root, "quarto", "illustration"), quarto = quarto)
render_site <- function(site_dir, quarto) {
  owd <- setwd(site_dir)
  on.exit(setwd(owd))
  status <- system2(quarto, c("render", "--output-dir", "_site"))
  return(status)
}
##########################################################################################
# PREVIEW A SITE
##########################################################################################
#' @title Preview a site
#' @description Starts the live preview of Quarto, which renders a page again whenever it is
#'   saved, until it is stopped.
#' @param site_dir path of the site, quarto/<site>
#' @param quarto path of Quarto, from \code{find_quarto()}
#' @param open_browser TRUE to open the site in the browser
#' @return exit status of Quarto, invisibly
#' @noRd
#' @examples
#' if (interactive()) {
#'   preview_site(site_dir = file.path(root, "quarto", "illustration"), quarto = quarto)
#' }
preview_site <- function(site_dir, quarto, open_browser = TRUE) {
  owd <- setwd(site_dir)
  on.exit(setwd(owd))
  status <- system2(quarto, c("preview", if (!open_browser) "--no-browser"))
  return(invisible(status))
}
##########################################################################################
# COPY A RENDERED SITE
##########################################################################################
#' @title Copy a rendered site
#' @description Copies the _site/ folder of a site to <to>/<site>, replacing what was there.
#' @param site_dir path of the site, quarto/<site>
#' @param to folder to copy the site into, such as _preview/ or docs/
#' @return TRUE when every file was copied and no old file was left behind, FALSE otherwise
#' @noRd
#' @examples
#' copied <- copy_site(
#'   site_dir = file.path(root, "quarto", "illustration"), to = file.path(root, "_preview")
#' )
copy_site <- function(site_dir, to) {
  dest <- file.path(to, basename(site_dir))
  rendered <- file.path(site_dir, "_site")
  files <- list.files(rendered, full.names = TRUE, all.files = TRUE, no.. = TRUE)
  if (!length(files)) {
    message("Nothing to copy: ", rendered, " is empty or missing")
    return(FALSE)
  }
  unlink(dest, recursive = TRUE)
  # a file that another program has open, such as a virus scanner, cannot be deleted: the new
  # site is still copied over what is left, and the old files it does not replace are reported
  left <- setdiff(
    list.files(dest, recursive = TRUE, all.files = TRUE),
    list.files(rendered, recursive = TRUE, all.files = TRUE)
  )
  if (length(left)) {
    message("Could not delete from ", dest, ": ", toString(left), ". A program may have them open")
  }
  dir.create(dest, recursive = TRUE, showWarnings = FALSE)
  if (!dir.exists(dest)) {
    message("Could not create ", dest)
    return(FALSE)
  }
  copied <- file.copy(files, dest, recursive = TRUE)
  if (!all(copied)) {
    message("Could not copy to ", dest, ": ", paste(basename(files[!copied]), collapse = ", "))
  }
  return(all(copied) && !length(left))
}
##########################################################################################
# BUILD A SITE
##########################################################################################
#' @title Build a site
#' @description Renders a site and copies it into each folder of \code{to}, rendering it once
#'   more when it fails on Windows, where a file may have been locked, or when a page changed
#'   while it rendered.
#' @param site_dir path of the site, quarto/<site>
#' @param quarto path of Quarto, from \code{find_quarto()}
#' @param to folders to copy the rendered site into, such as _preview/ and docs/
#' @return TRUE when the site rendered and was copied, FALSE otherwise
#' @importFrom tools file_path_sans_ext
#' @noRd
#' @examples
#' built <- build_site(
#'   site_dir = file.path(root, "quarto", "illustration"), quarto = quarto,
#'   to = file.path(root, "_preview")
#' )
build_site <- function(site_dir, quarto, to) {
  site <- basename(site_dir)
  cat("==== Rendering", site, "====\n")
  # the dates of the pages before rendering, to find the pages saved while the site renders
  pages <- list_site_pages(site_dir = site_dir)
  saved <- file.mtime(pages)
  status <- render_site(site_dir = site_dir, quarto = quarto)
  # On Windows a virus scanner or indexer can still have a page open that Quarto has just
  # written, and Quarto then stops with "user-mapped section open (os error 1224)" although
  # nothing is wrong with the page: a second render, from _freeze/, gets past it. A page with a
  # real error fails again
  if (status != 0 && .Platform$OS.type == "windows") {
    cat("\nRendering", site, "failed: rendering it once more, in case a file was locked\n")
    status <- render_site(site_dir = site_dir, quarto = quarto)
  }
  # A page saved while its site was rendering keeps the results of the version that Quarto read at
  # the start, under the fingerprint of the version saved, so it would never run again: its
  # _freeze/ is removed, also when the site failed, and the site rendered once more, which runs it
  dates <- file.mtime(pages)
  changed <- pages[!is.na(dates) & dates != saved]
  if (length(changed)) {
    changed_files <- basename(changed)
    cat("\nChanged while rendering:", paste(changed_files, collapse = ", "), "\n")
    freeze_dirs <- file.path(site_dir, "_freeze", tools::file_path_sans_ext(changed_files))
    unlink(freeze_dirs, recursive = TRUE)
    # a page whose results are still there would render from them again
    kept <- file.exists(file.path(freeze_dirs, "execute-results", "html.json"))
    if (any(kept)) {
      message(
        "Could not delete the _freeze/ of ", toString(changed_files[kept]),
        ": a program may have one of its files open"
      )
      return(FALSE)
    }
    if (status == 0) {
      cat("Rendering", site, "again\n")
      status <- render_site(site_dir = site_dir, quarto = quarto)
    }
  }
  if (status != 0) {
    return(FALSE)
  }
  copied <- vapply(to, function(folder) copy_site(site_dir = site_dir, to = folder), logical(1))
  return(all(copied))
}
##########################################################################################
# RUN THE SCRIPTS THAT FOLLOW RENDERING
##########################################################################################
#' @title Run the scripts that follow rendering
#' @description Runs the scripts that add the landing page, the See also links, the alt text of
#'   the plots, the RSS feed and the structured data to a folder of rendered sites.
#' @param docs_dir folder of the rendered sites, such as _preview/ or docs/
#' @param root path of the repository root
#' @param python path of Python, from \code{find_python()}
#' @return names of the scripts that failed, each with its folder, such as
#'   \code{"build_index.py (_preview/)"}, empty when every script worked
#' @noRd
#' @examples
#' failed <- run_post_render(docs_dir = file.path(root, "_preview"), root = root, python = python)
run_post_render <- function(docs_dir, root, python) {
  scripts <- c(
    "build_index.py", "add_see_also.py", "add_img_alt.py", "build_feed.py", "add_structured_data.py"
  )
  env <- c(DOCS_DIR = docs_dir)
  failed <- character(0)
  for (script in scripts) {
    status <- run_python(script = script, root = root, python = python, env = env)
    if (status != 0) {
      failed <- c(failed, paste0(script, " (", basename(docs_dir), "/)"))
    }
  }
  return(failed)
}
##########################################################################################
# FIND STALE PAGES
##########################################################################################
#' @title Find stale pages
#' @description Runs the check of the GitHub workflow, stale_pages.py, and returns the pages
#'   whose _freeze/ does not match them: GitHub would run their R code.
#' @param sites names of the sites to check
#' @param root path of the repository root
#' @param python path of Python, from \code{find_python()}
#' @return paths of the pages, empty when there are none, or NA when the check did not work
#' @noRd
#' @examples
#' stale <- find_stale_pages(sites = c("example", "illustration"), root = root, python = python)
find_stale_pages <- function(sites, root, python) {
  # system2() warns when the script fails; the warning is hidden, since the NA returned below
  # reports the failure
  check <- suppressWarnings(run_python(
    script = "stale_pages.py", root = root, python = python,
    env = c(SITES = paste(sites, collapse = " ")), stdout = TRUE
  ))
  prefix <- "^Pages that will run their R code: "
  line <- grep(prefix, check, value = TRUE)
  if (!is.null(attr(check, "status")) || length(line) != 1) {
    return(NA_character_)
  }
  pages <- sub(prefix, "", line)
  if (pages == "none") {
    return(character(0))
  }
  stale <- strsplit(pages, ", ", fixed = TRUE)[[1]]
  return(stale)
}
##########################################################################################
# ARGUMENTS
##########################################################################################
args <- commandArgs(trailingOnly = TRUE)
if (length(args)) {
  flags <- c("--preview", "--publish", "--no-browser")
  unknown <- setdiff(grep("^--", args, value = TRUE), flags)
  if (length(unknown)) {
    stop("Unknown option: ", toString(unknown), ". Options: ", toString(flags))
  }
  preview <- "--preview" %in% args
  publish <- "--publish" %in% args
  open_browser <- !"--no-browser" %in% args
  sites <- setdiff(args, flags)
}
##########################################################################################
# PATHS
##########################################################################################
root <- find_root()
if (!dir.exists(file.path(root, "quarto"))) {
  stop(
    "Run this from the repository root (the folder with quarto/ and docs/), ",
    "or source() it with chdir = TRUE."
  )
}
out_root <- file.path(root, "_preview")
docs_root <- file.path(root, "docs")
all_sites <- basename(list.dirs(file.path(root, "quarto"), recursive = FALSE))
all_sites <- all_sites[file.exists(file.path(root, "quarto", all_sites, "_quarto.yml"))]
if (!length(sites)) sites <- all_sites
sites <- unique(sites)
unknown <- setdiff(sites, all_sites)
if (length(unknown)) {
  stop(
    "No Quarto project at quarto/", paste(unknown, collapse = ", quarto/"),
    ". Sites: ", paste(all_sites, collapse = ", ")
  )
}
##########################################################################################
# QUARTO, R AND PYTHON
##########################################################################################
quarto <- find_quarto()
# make Quarto use the R that runs this script, not whichever R it finds first
Sys.setenv(QUARTO_R = R.home("bin"))
# Python builds the landing page and checks _freeze/
python <- find_python()
cat(
  "Quarto:", quarto, "\nR:     ", R.home("bin"),
  "\nPython:", if (is.na(python)) "not found" else python, "\n\n"
)
##########################################################################################
# LIVE PREVIEW
##########################################################################################
if (preview) {
  if (length(sites) != 1) {
    stop("--preview works with one site, e.g. Rscript render.R illustration --preview")
  }
  cat("Live preview of", sites, "(press Ctrl+C, or Esc in RStudio, to stop)\n")
  site_dir <- file.path(root, "quarto", sites)
  preview_site(site_dir = site_dir, quarto = quarto, open_browser = open_browser)
} else {
  ##########################################################################################
  # RENDER
  ##########################################################################################
  # without Python, docs/ would get the pages without what the scripts add to them
  if (publish && is.na(python)) {
    stop(
      "--publish needs Python: without it the pages in docs/ would lose the See also links, ",
      "the alt text and the structured data, and index.html and feed.xml would not be rebuilt."
    )
  }
  # folders the rendered sites go into
  output_dirs <- c(out_root, if (publish) docs_root)
  failed_sites <- character(0)
  failed_steps <- character(0)
  # A page whose title or description alone changed gets them in its _freeze/, instead of running
  # its R code again (.github/scripts/refreeze_front_matter.py). It runs over every site, as the
  # check of _freeze/ below does, so that the check does not count such a page as changed
  if (!is.na(python)) {
    status <- run_python(
      script = "refreeze_front_matter.py", root = root, python = python,
      env = c(SITES = paste(all_sites, collapse = " "))
    )
    if (status != 0) failed_steps <- c(failed_steps, "refreeze_front_matter.py")
  }
  for (site in sites) {
    site_dir <- file.path(root, "quarto", site)
    built <- build_site(site_dir = site_dir, quarto = quarto, to = output_dirs)
    if (!built) failed_sites <- c(failed_sites, site)
  }
  ##########################################################################################
  # LANDING PAGE, SEE ALSO LINKS, ALT TEXT, RSS FEED AND STRUCTURED DATA
  ##########################################################################################
  if (!is.na(python)) {
    for (docs_dir in output_dirs) {
      failed_scripts <- run_post_render(docs_dir = docs_dir, root = root, python = python)
      failed_steps <- c(failed_steps, failed_scripts)
    }
  } else {
    message(
      "Python not found: skipped the update of _freeze/ for pages whose front matter alone ",
      "changed, the landing page (index.html), the See also links, the alt text of the plots, ",
      "the feed (feed.xml), the structured data and the check of _freeze/."
    )
  }
  ##########################################################################################
  # CHECK OF _FREEZE/
  ##########################################################################################
  # The same check as the GitHub workflow, over every site: a page whose _freeze/ does not match
  # it would make GitHub run its R code, with every package of the site, instead of rendering it
  # from _freeze/
  if (!is.na(python)) {
    stale <- find_stale_pages(sites = all_sites, root = root, python = python)
    if (anyNA(stale)) {
      failed_steps <- c(failed_steps, "stale_pages.py")
      message("\nCould not check _freeze/: stale_pages.py did not work. See the messages above.")
    } else if (length(stale)) {
      message(
        "\nThese pages changed since their code last ran: ", paste(stale, collapse = ", "), "\n",
        "Render their sites before you push, or GitHub has to run them itself: ",
        "Rscript render.R ", paste(unique(sub("^quarto/([^/]+)/.*", "\\1", stale)), collapse = " ")
      )
    } else {
      cat(
        "\nEvery page with R code matches its _freeze/:",
        "GitHub can render all of them without running R code.\n"
      )
    }
  }
  ##########################################################################################
  # RESULT
  ##########################################################################################
  if (length(failed_sites) || length(failed_steps)) {
    stop(
      if (length(failed_sites)) paste0("These sites failed: ", toString(failed_sites), ". "),
      if (length(failed_steps)) paste0("These scripts failed: ", toString(failed_steps), ". "),
      "See the messages above."
    )
  }
  cat("\nDone. Output in", out_root, if (publish) paste("and", docs_root), "\n")
  cat(
    "Commit the changed pages together with quarto/<site>/_freeze/",
    if (publish) " and docs/", ", then push.\n",
    sep = ""
  )
  # the site when there is one, otherwise the landing page that links every site
  index <- file.path(out_root, "index.html")
  if (length(sites) == 1) index <- file.path(out_root, sites, "index.html")
  if (open_browser && file.exists(index)) utils::browseURL(index)
}
