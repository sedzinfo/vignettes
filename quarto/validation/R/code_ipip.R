##########################################################################################
# FUNCTIONS OF THE IPIP PAGES
##########################################################################################
# The pages that validate the IPIP inventories in the Eugene-Springfield Community Sample
# use these functions. Their data are data/df_escs.rda, data/escs_key.csv and
# data/escs_scales.csv: data/prepare_escs.R says what is in them and where they come from.
##########################################################################################
# COMPUTE INVENTORY
##########################################################################################
#' @title Compute inventory
#' @description Scores the scales of an IPIP inventory for the people who answered enough of its items.
#' @param data data frame with one row per person and one column per item, such as \code{df_escs}
#' @param key scoring key with the columns \code{inventory}, \code{scale}, \code{code}, \code{key} and \code{text}
#' @param scales table of scales with the columns \code{inventory}, \code{scale}, \code{label} and \code{domain}
#' @param inventory name of the inventory in \code{key} and \code{scales}
#' @param domains groups of scales to keep, or \code{NULL} to keep all of them
#' @param minimum share of the items of every scale that a person must have answered
#' @return list of the people (\code{people}), their scale scores (\code{scores}), their answers with the negatively keyed items reversed (\code{items}), the key (\code{key}) and the scales (\code{scales})
#' @details On the answer scale from 1 to 5 a reversed answer is \eqn{6 - x}. A score is the mean of the answered items of its scale.
#' @noRd
#' @examples
#' inventory <- compute_inventory(
#'   data = df_escs, key = key, scales = scales, inventory = "bisbas"
#' )
#' colMeans(inventory$scores)
compute_inventory <- function(data, key, scales, inventory, domains = NULL, minimum = 0.8) {
  scales <- scales[scales$inventory == inventory, ]
  if (!is.null(domains)) {
    scales <- scales[scales$domain %in% domains, ]
  }
  key <- key[key$inventory == inventory & key$scale %in% scales$scale, ]
  position <- match(key$scale, scales$scale)
  key$label <- scales$label[position]
  key$domain <- scales$domain[position]
  items <- as.matrix(data[, key$code])
  reversed <- key$key == -1
  items[, reversed] <- 6 - items[, reversed]
  colnames(items) <- paste(key$scale, key$code)
  columns <- split(seq_len(nrow(key)), factor(key$label, levels = scales$label))
  answered <- sapply(columns, function(x) rowMeans(!is.na(items[, x])))
  keep <- rowSums(answered < minimum) == 0
  items <- items[keep, ]
  scores <- sapply(columns, function(x) rowMeans(items[, x], na.rm = TRUE))
  people <- data[keep, c("id", "sex", "age")]
  rownames(people) <- rownames(items) <- rownames(scales) <- rownames(key) <- NULL
  result <- list(
    people = people, scores = as.data.frame(scores), items = items, key = key, scales = scales
  )
  return(result)
}
##########################################################################################
# COMPUTE ITEMS
##########################################################################################
#' @title Compute items
#' @description Correlates each item with the rest of its own scale and with the other scales of the inventory.
#' @param inventory list from \code{compute_inventory()}
#' @return data frame with one row per item: the correlation with the other items of its scale (\code{own}), the largest correlation with another scale (\code{other}, by absolute value) and the name of that scale (\code{nearest})
#' @details An item is left out of every scale it is correlated with, so an item that belongs to two scales doesn't correlate with itself.
#' @noRd
#' @examples
#' inventory <- compute_inventory(
#'   data = df_escs, key = key, scales = scales, inventory = "bisbas"
#' )
#' items <- compute_items(inventory = inventory)
#' mean(items$own > abs(items$other))
compute_items <- function(inventory) {
  key <- inventory$key
  answers <- inventory$items
  labels <- inventory$scales$label
  r <- sapply(labels, function(label) {
    correlations <- vapply(seq_len(nrow(key)), function(i) {
      rest <- which(key$label == label & key$code != key$code[i])
      total <- rowMeans(answers[, rest, drop = FALSE], na.rm = TRUE)
      return(stats::cor(answers[, i], total, use = "complete.obs"))
    }, numeric(1))
    return(correlations)
  })
  own <- cbind(seq_len(nrow(key)), match(key$label, labels))
  result <- key[, c("domain", "label", "code", "key", "text")]
  result$own <- r[own]
  if (length(labels) > 1) {
    r[own] <- NA
    nearest <- apply(abs(r), 1, which.max)
    result$other <- r[cbind(seq_len(nrow(key)), nearest)]
    result$nearest <- labels[nearest]
  }
  return(result)
}
##########################################################################################
# COMPUTE ALPHA
##########################################################################################
#' @title Compute alpha
#' @description Computes Cronbach's alpha of some items.
#' @param items matrix or data frame with one column per item, all scored in the same direction
#' @return alpha
#' @details With \eqn{k} items, item variances \eqn{\sigma_i^2} and total variance \eqn{\sigma_X^2}
#' \deqn{\alpha = \frac{k}{k - 1} \left(1 - \frac{\sum_i \sigma_i^2}{\sigma_X^2}\right)}
#' @noRd
#' @examples
#' inventory <- compute_inventory(
#'   data = df_escs, key = key, scales = scales, inventory = "bisbas"
#' )
#' compute_alpha(items = inventory$items[, inventory$key$label == "Drive"])
compute_alpha <- function(items) {
  covariance <- stats::cov(items, use = "pairwise.complete.obs")
  k <- ncol(covariance)
  result <- k / (k - 1) * (1 - sum(diag(covariance)) / sum(covariance))
  return(result)
}
##########################################################################################
# COMPUTE RELIABILITY
##########################################################################################
#' @title Compute reliability
#' @description Computes the reliability of each scale of an inventory and adds the published values.
#' @param inventory list from \code{compute_inventory()}
#' @return data frame with one row per scale: number of items (\code{items}), Cronbach's alpha (\code{alpha}), McDonald's omega of one factor (\code{omega}), the mean correlation between the items (\code{mean_r}) and the values published at ipip.ori.org for the scale (\code{published}) and for the original scale it stands for (\code{original_alpha}, \code{r_original} and \code{r_corrected})
#' @details \code{compute_alpha()} has the formula of alpha. With the loadings \eqn{\lambda_i} of one factor
#' \deqn{\omega = \frac{(\sum_i \lambda_i)^2}{(\sum_i \lambda_i)^2 + \sum_i (1 - \lambda_i^2)}}
#' @importFrom psych fa
#' @noRd
#' @examples
#' inventory <- compute_inventory(
#'   data = df_escs, key = key, scales = scales, inventory = "bisbas"
#' )
#' compute_reliability(inventory = inventory)
compute_reliability <- function(inventory) {
  scales <- inventory$scales
  result <- do.call(rbind, lapply(scales$label, function(label) {
    answers <- inventory$items[, inventory$key$label == label]
    r <- stats::cor(answers, use = "pairwise.complete.obs")
    loadings <- as.vector(psych::fa(r, nfactors = 1, fm = "minres")$loadings)
    row <- data.frame(
      label = label,
      items = ncol(answers),
      alpha = compute_alpha(items = answers),
      omega = sum(loadings)^2 / (sum(loadings)^2 + sum(1 - loadings^2)),
      mean_r = mean(r[lower.tri(r)])
    )
    return(row)
  }))
  result <- cbind(
    domain = scales$domain, result, original = scales$original, published = scales$alpha,
    scales[, c("original_alpha", "r_original", "r_corrected")]
  )
  return(result)
}
##########################################################################################
# COMPUTE DIMENSIONS
##########################################################################################
#' @title Compute dimensions
#' @description Computes what helps to choose the number of factors: eigenvalues, parallel analysis, the minimum average partial test and the fit of factor models.
#' @param scores data frame of scale scores or items without missing values
#' @param maximum largest number of factors to fit
#' @param samples number of random samples in the parallel analysis
#' @return list of the eigenvalues with their limit from random data (\code{eigenvalues}), the number of factors by parallel analysis (\code{parallel}) and by the minimum average partial test (\code{map}), and the fit of the models with 1 to \code{maximum} factors (\code{fits})
#' @details Parallel analysis (Horn, 1965) keeps the first factors whose eigenvalue is above the 95th percentile of the eigenvalues of random normal data with as many people and variables.
#' @importFrom psych fa vss
#' @noRd
#' @examples
#' inventory <- compute_inventory(
#'   data = df_escs, key = key, scales = scales, inventory = "jpi"
#' )
#' set.seed(1)
#' compute_dimensions(scores = inventory$scores, maximum = 7)$parallel
compute_dimensions <- function(scores, maximum = 8, samples = 100) {
  n <- nrow(scores)
  p <- ncol(scores)
  observed <- eigen(stats::cor(scores), symmetric = TRUE, only.values = TRUE)$values
  random <- replicate(samples, {
    x <- matrix(stats::rnorm(n * p), nrow = n)
    eigen(stats::cor(x), symmetric = TRUE, only.values = TRUE)$values
  })
  limit <- apply(random, 1, stats::quantile, probs = 0.95)
  below <- which(observed <= limit)
  fits <- do.call(rbind, lapply(seq_len(maximum), function(k) {
    fit <- suppressWarnings(psych::fa(scores, nfactors = k, rotate = "none", fm = "ml"))
    return(data.frame(factors = k, tli = fit$TLI, rmsea = fit$RMSEA[[1]], bic = fit$BIC))
  }))
  map <- psych::vss(scores, n = maximum + 1, rotate = "none", fm = "pc", plot = FALSE)$map
  result <- list(
    eigenvalues = data.frame(factor = seq_len(p), eigenvalue = observed, limit = limit),
    parallel = if (length(below)) below[1] - 1 else p,
    map = which.min(map),
    fits = fits
  )
  return(result)
}
##########################################################################################
# COMPUTE FACTORS
##########################################################################################
#' @title Compute factors
#' @description Fits an exploratory factor analysis and names each factor after a group of scales or after another measure.
#' @param scores data frame of scale scores or items without missing values
#' @param factors number of factors
#' @param groups group that each column of \code{scores} belongs to, in the order of the columns: the factors are named after the groups
#' @param reference data frame with other scores of the same people, such as \code{compute_big_five_scores()}: the factors are named after its columns
#' @param rotate rotation of \code{psych::fa()}
#' @return list of the loadings (\code{loadings}), the correlations of the factors (\code{phi}), the values that the names come from (\code{match}: the mean loading of each group or the correlation with each measure), whether each column has its largest loading on the factor of its own group (\code{own}) and the fit from \code{psych::fa()} (\code{fit})
#' @details The factors get their names one at a time: the factor and the group with the largest mean loading (or the factor and the measure with the largest correlation) go together, then the largest among the rest. A factor is turned around when that value is negative. Without \code{groups} and \code{reference} the factors are numbered.
#' @importFrom psych fa
#' @noRd
#' @examples
#' inventory <- compute_inventory(
#'   data = df_escs, key = key, scales = scales, inventory = "jpi"
#' )
#' factors <- compute_factors(
#'   scores = inventory$scores, factors = 5, groups = inventory$scales$domain
#' )
#' factors$loadings
compute_factors <- function(scores, factors, groups = NULL, reference = NULL, rotate = "oblimin") {
  fit <- psych::fa(scores, nfactors = factors, rotate = rotate, fm = "ml")
  loadings <- unclass(fit$loadings)
  phi <- fit$Phi
  if (is.null(phi)) {
    phi <- diag(factors)
  }
  names <- paste("Factor", seq_len(factors))
  sign <- ifelse(colSums(loadings) < 0, -1, 1)
  match <- NULL
  if (!is.null(reference)) {
    match <- stats::cor(reference, fit$scores, use = "pairwise.complete.obs")
  } else if (!is.null(groups)) {
    groups <- factor(groups, levels = unique(groups))
    match <- apply(loadings, 2, function(x) tapply(x, groups, mean))
  }
  if (!is.null(match)) {
    left <- abs(match)
    for (i in seq_len(min(dim(match)))) {
      cell <- which(left == max(left, na.rm = TRUE), arr.ind = TRUE)[1, ]
      names[cell[2]] <- rownames(match)[cell[1]]
      sign[cell[2]] <- ifelse(match[cell[1], cell[2]] < 0, -1, 1)
      left[cell[1], ] <- left[, cell[2]] <- NA
    }
    match <- sweep(match, 2, sign, "*")
    colnames(match) <- names
  }
  loadings <- sweep(loadings, 2, sign, "*")
  phi <- phi * outer(sign, sign)
  dimnames(phi) <- list(names, names)
  colnames(loadings) <- names
  order <- order(match(names, c(rownames(match), names)))
  loadings <- loadings[, order, drop = FALSE]
  largest <- colnames(loadings)[apply(abs(loadings), 1, which.max)]
  result <- list(
    loadings = loadings, phi = phi[order, order, drop = FALSE], match = match[, order, drop = FALSE],
    own = if (!is.null(groups)) largest == as.character(groups), fit = fit
  )
  return(result)
}
##########################################################################################
# COMPUTE CFA
##########################################################################################
#' @title Compute CFA
#' @description Fits a confirmatory factor analysis to the items of an inventory.
#' @param inventory list from \code{compute_inventory()}
#' @param factors named list with the codes of the items of each factor
#' @return list of the fit measures (\code{fit}), the standardized loadings (\code{loadings}), the correlations of the factors (\code{phi}) and the number of people (\code{n})
#' @details The model is fitted by maximum likelihood with robust standard errors to the people who answered every item. The variance of each factor is fixed at 1.
#' @importFrom lavaan cfa fitMeasures standardizedSolution lavInspect
#' @noRd
#' @examples
#' inventory <- compute_inventory(
#'   data = df_escs, key = key, scales = scales, inventory = "bisbas"
#' )
#' codes <- split(inventory$key$code, inventory$key$label)
#' compute_cfa(inventory = inventory, factors = codes)$fit
compute_cfa <- function(inventory, factors) {
  answers <- as.data.frame(inventory$items)
  names(answers) <- inventory$key$code
  terms <- vapply(factors, paste, character(1), collapse = " + ")
  model <- paste(sprintf("factor%d =~ %s", seq_along(factors), terms), collapse = "\n")
  fit <- lavaan::cfa(model, data = answers[, unique(unlist(factors))], estimator = "MLR", std.lv = TRUE)
  measures <- lavaan::fitMeasures(fit, c("cfi.robust", "tli.robust", "rmsea.robust", "srmr", "bic"))
  names(measures) <- c("cfi", "tli", "rmsea", "srmr", "bic")
  loadings <- lavaan::standardizedSolution(fit)
  loadings <- loadings[loadings$op == "=~", ]
  loadings <- data.frame(
    factor = names(factors)[as.integer(sub("factor", "", loadings$lhs))], code = loadings$rhs,
    loading = loadings$est.std
  )
  phi <- unclass(lavaan::lavInspect(fit, "cor.lv"))
  dimnames(phi) <- list(names(factors), names(factors))
  result <- list(
    fit = unclass(measures), loadings = loadings, phi = phi, n = lavaan::lavInspect(fit, "nobs")
  )
  return(result)
}
##########################################################################################
# COMPUTE BIG FIVE SCORES
##########################################################################################
#' @title Compute Big Five scores
#' @description Scores the Big Five of the people of an inventory.
#' @param inventory list from \code{compute_inventory()}
#' @param data data frame with the answers, as in \code{compute_inventory()}
#' @param key scoring key of all the inventories
#' @param scales table of scales of all the inventories
#' @param exclude codes of the items to leave out, such as those of the scale to compare with
#' @param reference inventory that measures the Big Five
#' @return data frame with one row per person and one column per domain; a score is missing when more than a fifth of its items are
#' @noRd
#' @examples
#' inventory <- compute_inventory(
#'   data = df_escs, key = key, scales = scales, inventory = "bisbas"
#' )
#' scores <- compute_big_five_scores(
#'   inventory = inventory, data = df_escs, key = key, scales = scales,
#'   exclude = inventory$key$code
#' )
#' colMeans(scores)
compute_big_five_scores <- function(inventory, data, key, scales, exclude = NULL,
                                    reference = "big5domain20") {
  scales <- scales[scales$inventory == reference, ]
  key <- key[key$inventory == reference & !key$code %in% exclude, ]
  answers <- as.matrix(data[match(inventory$people$id, data$id), key$code])
  answers[, key$key == -1] <- 6 - answers[, key$key == -1]
  result <- sapply(scales$scale, function(scale) {
    x <- answers[, key$scale == scale, drop = FALSE]
    return(ifelse(rowMeans(is.na(x)) > 0.2, NA, rowMeans(x, na.rm = TRUE)))
  })
  result <- as.data.frame(result)
  names(result) <- scales$label
  return(result)
}
##########################################################################################
# COMPUTE BIG FIVE
##########################################################################################
#' @title Compute Big Five
#' @description Correlates the scales of an inventory with the Big Five of the same people.
#' @param inventory list from \code{compute_inventory()}
#' @param data data frame with the answers, as in \code{compute_inventory()}
#' @param key scoring key of all the inventories
#' @param scales table of scales of all the inventories
#' @param reference inventory that measures the Big Five
#' @return data frame with one row per scale: its correlations with the five domains, the share of its variance that the five explain together (\code{r_squared}, adjusted) and the number of items it shares with them (\code{shared})
#' @details The items that a scale shares with the Big Five scales are left out of the Big Five scores that the scale is correlated with.
#' @noRd
#' @examples
#' inventory <- compute_inventory(
#'   data = df_escs, key = key, scales = scales, inventory = "bisbas"
#' )
#' compute_big_five(
#'   inventory = inventory, data = df_escs, key = key, scales = scales
#' )
compute_big_five <- function(inventory, data, key, scales, reference = "big5domain20") {
  codes <- key$code[key$inventory == reference]
  result <- do.call(rbind, lapply(inventory$scales$label, function(label) {
    items <- inventory$key$code[inventory$key$label == label]
    domains <- compute_big_five_scores(
      inventory = inventory, data = data, key = key, scales = scales, exclude = items, reference = reference
    )
    score <- inventory$scores[[label]]
    row <- data.frame(
      domain = inventory$scales$domain[inventory$scales$label == label], label = label,
      stats::cor(score, domains, use = "complete.obs"),
      r_squared = summary(stats::lm(score ~ as.matrix(domains)))$adj.r.squared,
      shared = sum(codes %in% items), check.names = FALSE
    )
    return(row)
  }))
  rownames(result) <- NULL
  return(result)
}
##########################################################################################
# COMPUTE DIFFERENCES
##########################################################################################
#' @title Compute differences
#' @description Compares the scale scores of women and men and correlates them with age.
#' @param inventory list from \code{compute_inventory()}
#' @return data frame with one row per scale and measure: \code{"women - men (d)"} is Cohen's d and \code{"age (r)"} is the correlation with age, each with its 95 percent confidence interval (\code{lower} and \code{upper})
#' @details With the pooled standard deviation \eqn{s_p} of \eqn{n_w} women and \eqn{n_m} men
#' \deqn{d = \frac{\bar{x}_w - \bar{x}_m}{s_p}, \qquad SE_d = \sqrt{\frac{1}{n_w} + \frac{1}{n_m} + \frac{d^2}{2 (n_w + n_m)}}}
#' The interval of the correlation comes from Fisher's transformation.
#' @noRd
#' @examples
#' inventory <- compute_inventory(
#'   data = df_escs, key = key, scales = scales, inventory = "bisbas"
#' )
#' compute_differences(inventory = inventory)
compute_differences <- function(inventory) {
  women <- which(inventory$people$sex == "Women")
  men <- which(inventory$people$sex == "Men")
  result <- do.call(rbind, lapply(inventory$scales$label, function(label) {
    x <- inventory$scores[[label]]
    n <- c(length(women), length(men))
    pooled <- sqrt(sum((n - 1) * c(stats::var(x[women]), stats::var(x[men]))) / (sum(n) - 2))
    d <- (mean(x[women]) - mean(x[men])) / pooled
    error <- sqrt(sum(1 / n) + d^2 / (2 * sum(n)))
    age <- stats::cor.test(x, inventory$people$age)
    row <- data.frame(
      domain = inventory$scales$domain[inventory$scales$label == label],
      label = label,
      measure = c("women - men (d)", "age (r)"),
      estimate = c(d, age$estimate),
      lower = c(d - 1.96 * error, age$conf.int[1]),
      upper = c(d + 1.96 * error, age$conf.int[2])
    )
    return(row)
  }))
  rownames(result) <- NULL
  return(result)
}
##########################################################################################
# GENERATE THEME
##########################################################################################
#' @title Generate theme
#' @description Generates the ggplot2 theme of the plots on the IPIP pages.
#' @param legend position of the legend: "top" for points and lines, "bottom" for a color scale
#' @return ggplot2 theme
#' @importFrom ggplot2 theme_bw theme element_text margin unit
#' @noRd
#' @examples
#' ggplot2::ggplot(mtcars, ggplot2::aes(x = wt, y = mpg)) +
#'   ggplot2::geom_point() +
#'   generate_theme()
generate_theme <- function(legend = "top") {
  result <- ggplot2::theme_bw(base_size = 10) +
    ggplot2::theme(legend.position = legend, plot.title.position = "plot")
  if (legend == "bottom") {
    result <- result +
      ggplot2::theme(
        legend.key.width = ggplot2::unit(1.2, "cm"), legend.key.height = ggplot2::unit(0.25, "cm"),
        legend.title = ggplot2::element_text(margin = ggplot2::margin(r = 10))
      )
  }
  return(result)
}
##########################################################################################
# PLOT ITEMS
##########################################################################################
#' @title Plot items
#' @description Plots the correlation of each item with the other items of its scale.
#' @param items data frame from \code{compute_items()}
#' @param title title of the plot
#' @return ggplot with one row per scale and one point per item
#' @importFrom ggplot2 ggplot aes geom_vline geom_point scale_color_manual labs
#' @noRd
#' @examples
#' inventory <- compute_inventory(
#'   data = df_escs, key = key, scales = scales, inventory = "bisbas"
#' )
#' plot_items(items = compute_items(inventory = inventory))
plot_items <- function(items, title = "Each item against the rest of its scale") {
  own <- label <- direction <- NULL
  items$label <- factor(items$label, levels = rev(unique(items$label)))
  items$direction <- factor(items$key, levels = c(1, -1), labels = c("+ keyed", "- keyed (reversed)"))
  result <- ggplot2::ggplot(items, ggplot2::aes(x = own, y = label, color = direction)) +
    ggplot2::geom_vline(xintercept = 0, color = "grey60") +
    ggplot2::geom_point(
      size = 2, alpha = 0.8, position = ggplot2::position_jitter(width = 0, height = 0.15, seed = 1)
    ) +
    ggplot2::scale_color_manual(values = c("#2a78d6", "#eb6834"), name = NULL) +
    ggplot2::labs(x = "correlation with the other items of the scale", y = NULL, title = title) +
    generate_theme()
  return(result)
}
##########################################################################################
# PLOT COMPARISON
##########################################################################################
#' @title Plot comparison
#' @description Plots two or three values of each scale on one line.
#' @param values data frame with the name of the scale in its first column and the values to compare in the others; the names of these columns go to the legend
#' @param x title of the x axis
#' @param title title of the plot
#' @return ggplot with one row per scale
#' @importFrom ggplot2 ggplot aes geom_line geom_point geom_vline scale_color_manual labs
#' @noRd
#' @examples
#' values <- data.frame(
#'   scale = c("Drive", "Anxiety"), short = c(0.7, 0.8), long = c(0.8, 0.9)
#' )
#' plot_comparison(values = values, x = "alpha", title = "Short and long scales")
plot_comparison <- function(values, x, title) {
  label <- value <- source <- NULL
  sources <- names(values)[-1]
  data <- data.frame(
    label = factor(rep(values[[1]], length(sources)), levels = rev(values[[1]])),
    source = factor(rep(sources, each = nrow(values)), levels = sources),
    value = unlist(values[-1], use.names = FALSE)
  )
  data <- data[!is.na(data$value), ]
  result <- ggplot2::ggplot(data, ggplot2::aes(x = value, y = label))
  if (min(data$value) < 0) {
    result <- result + ggplot2::geom_vline(xintercept = 0, color = "grey60")
  }
  result <- result +
    ggplot2::geom_line(ggplot2::aes(group = label), color = "grey75") +
    ggplot2::geom_point(ggplot2::aes(color = source), size = 2.5) +
    ggplot2::scale_color_manual(values = c("#2a78d6", "#eb6834", "#00b894"), name = NULL) +
    ggplot2::labs(x = x, y = NULL, title = title) +
    generate_theme()
  return(result)
}
##########################################################################################
# PLOT RELIABILITY
##########################################################################################
#' @title Plot reliability
#' @description Plots the alpha of each scale next to the alpha of the original scale it stands for.
#' @param reliability data frame from \code{compute_reliability()}
#' @param original name of the original inventory
#' @param title title of the plot
#' @return ggplot with one row per scale
#' @noRd
#' @examples
#' inventory <- compute_inventory(
#'   data = df_escs, key = key, scales = scales, inventory = "jpi"
#' )
#' reliability <- compute_reliability(inventory = inventory)
#' plot_reliability(reliability = reliability, original = "JPI-R")
plot_reliability <- function(reliability, original,
                             title = "Reliability of the IPIP and the original scales") {
  values <- data.frame(reliability$label, reliability$alpha, reliability$original_alpha)
  names(values) <- c("scale", "IPIP scale (this sample)", paste(original, "scale (published)"))
  result <- plot_comparison(values = values, x = "Cronbach's alpha", title = title)
  return(result)
}
##########################################################################################
# PLOT CORRELATIONS
##########################################################################################
#' @title Plot correlations
#' @description Plots the correlations between scales as a heat map.
#' @param scores data frame of scale scores
#' @param groups group that each column of \code{scores} belongs to, or \code{NULL}; lines separate the groups
#' @param title title of the plot
#' @param size size of the axis text in points
#' @return ggplot; the cells show their value when there are 16 scales or fewer
#' @importFrom ggplot2 ggplot aes geom_tile geom_text scale_fill_gradient2 theme
#' @noRd
#' @examples
#' inventory <- compute_inventory(
#'   data = df_escs, key = key, scales = scales, inventory = "jpi"
#' )
#' plot_correlations(scores = inventory$scores, groups = inventory$scales$domain)
plot_correlations <- function(scores, groups = NULL, title = "Correlations between the scales", size = 8) {
  x <- y <- r <- NULL
  names <- names(scores)
  p <- length(names)
  correlations <- stats::cor(scores)
  data <- data.frame(
    x = factor(rep(names, each = p), levels = names),
    y = factor(rep(names, p), levels = rev(names)),
    r = as.vector(correlations)
  )
  result <- ggplot2::ggplot(data, ggplot2::aes(x = x, y = y, fill = r)) +
    ggplot2::geom_tile(color = "white", linewidth = 0.3) +
    ggplot2::scale_fill_gradient2(
      low = "#2166ac", mid = "#f7f7f7", high = "#d6604d", midpoint = 0, limits = c(-1, 1), name = "r"
    ) +
    ggplot2::labs(x = NULL, y = NULL, title = title) +
    generate_theme(legend = "bottom") +
    ggplot2::theme(
      axis.text = ggplot2::element_text(size = size), panel.grid = ggplot2::element_blank(),
      axis.text.x = ggplot2::element_text(angle = 90, hjust = 1, vjust = 0.5)
    )
  if (p <= 16) {
    result <- result +
      ggplot2::geom_text(ggplot2::aes(label = format_decimal(r)), size = 2.8)
  }
  if (!is.null(groups)) {
    ends <- which(utils::head(groups, -1) != utils::tail(groups, -1)) + 0.5
    result <- result +
      ggplot2::geom_vline(xintercept = ends, color = "grey30", linewidth = 0.3) +
      ggplot2::geom_hline(yintercept = p + 1 - ends, color = "grey30", linewidth = 0.3)
  }
  return(result)
}
##########################################################################################
# PLOT DIMENSIONS
##########################################################################################
#' @title Plot dimensions
#' @description Plots the eigenvalues next to those of random data.
#' @param dimensions list from \code{compute_dimensions()}
#' @param maximum number of eigenvalues to show
#' @param title title of the plot
#' @return ggplot
#' @importFrom ggplot2 ggplot aes geom_line geom_point scale_color_manual labs
#' @noRd
#' @examples
#' inventory <- compute_inventory(
#'   data = df_escs, key = key, scales = scales, inventory = "jpi"
#' )
#' plot_dimensions(dimensions = compute_dimensions(scores = inventory$scores))
plot_dimensions <- function(dimensions, maximum = 15, title = "Eigenvalues and parallel analysis") {
  factor <- value <- source <- NULL
  eigenvalues <- utils::head(dimensions$eigenvalues, maximum)
  levels <- c("this sample", "random data (95th percentile)")
  data <- data.frame(
    factor = rep(eigenvalues$factor, 2),
    value = c(eigenvalues$eigenvalue, eigenvalues$limit),
    source = base::factor(rep(levels, each = nrow(eigenvalues)), levels = levels)
  )
  result <- ggplot2::ggplot(data, ggplot2::aes(x = factor, y = value, color = source)) +
    ggplot2::geom_line(linewidth = 0.7) +
    ggplot2::geom_point(size = 2.2) +
    ggplot2::scale_color_manual(values = c("#2a78d6", "grey55"), name = NULL) +
    ggplot2::scale_x_continuous(breaks = eigenvalues$factor, minor_breaks = NULL) +
    ggplot2::labs(x = "factor", y = "eigenvalue", title = title) +
    generate_theme()
  return(result)
}
##########################################################################################
# PLOT LOADINGS
##########################################################################################
#' @title Plot loadings
#' @description Plots a loading matrix as a heat map, with the scales in their groups.
#' @param loadings matrix with one row per scale and one column per factor
#' @param groups group that each row of \code{loadings} belongs to, or \code{NULL}
#' @param title title of the plot
#' @param threshold smallest absolute loading that is written in its cell; a note under the plot says so
#' @param name title of the color scale
#' @return ggplot
#' @importFrom ggplot2 ggplot aes geom_tile geom_text scale_fill_gradient2 facet_grid theme
#' @noRd
#' @examples
#' inventory <- compute_inventory(
#'   data = df_escs, key = key, scales = scales, inventory = "jpi"
#' )
#' factors <- compute_factors(
#'   scores = inventory$scores, factors = 5, groups = inventory$scales$domain
#' )
#' plot_loadings(loadings = factors$loadings, groups = inventory$scales$domain)
plot_loadings <- function(loadings, groups = NULL, title = "Factor loadings", threshold = 0.3,
                          name = "loading") {
  factor <- scale <- loading <- NULL
  scales <- rownames(loadings)
  data <- data.frame(
    scale = base::factor(rep(scales, ncol(loadings)), levels = rev(scales)),
    factor = base::factor(rep(colnames(loadings), each = nrow(loadings)), levels = colnames(loadings)),
    loading = as.vector(loadings)
  )
  data$text <- ifelse(abs(data$loading) >= threshold, format_decimal(data$loading), "")
  result <- ggplot2::ggplot(data, ggplot2::aes(x = factor, y = scale, fill = loading)) +
    ggplot2::geom_tile(color = "white", linewidth = 0.3) +
    ggplot2::geom_text(ggplot2::aes(label = text), size = 2.8) +
    ggplot2::scale_fill_gradient2(
      low = "#2166ac", mid = "#f7f7f7", high = "#d6604d", midpoint = 0, limits = c(-1, 1),
      oob = scales::squish, name = name
    ) +
    ggplot2::scale_x_discrete(labels = format_label) +
    ggplot2::labs(x = NULL, y = NULL, title = title) +
    generate_theme(legend = "bottom") +
    ggplot2::theme(
      panel.grid = ggplot2::element_blank(),
      strip.text.y = ggplot2::element_text(angle = 0, size = 8, hjust = 0)
    )
  if (any(data$text == "")) {
    limit <- format_decimal(threshold)
    result <- result +
      ggplot2::labs(caption = paste0("Cells without a number are between -", limit, " and ", limit))
  }
  if (!is.null(groups)) {
    result$data$group <- base::factor(rep(groups, ncol(loadings)), levels = unique(groups))
    result <- result + ggplot2::facet_grid(group ~ ., scales = "free_y", space = "free_y")
  }
  return(result)
}
##########################################################################################
# PLOT DIFFERENCES
##########################################################################################
#' @title Plot differences
#' @description Plots the differences between women and men and the correlations with age.
#' @param differences data frame from \code{compute_differences()}
#' @param title title of the plot
#' @return ggplot with one panel per measure; the lines are 95 percent confidence intervals
#' @importFrom ggplot2 ggplot aes geom_vline geom_segment geom_point facet_wrap labs
#' @noRd
#' @examples
#' inventory <- compute_inventory(
#'   data = df_escs, key = key, scales = scales, inventory = "bisbas"
#' )
#' plot_differences(differences = compute_differences(inventory = inventory))
plot_differences <- function(differences, title = "Sex and age") {
  estimate <- lower <- upper <- label <- NULL
  differences$label <- factor(differences$label, levels = rev(unique(differences$label)))
  differences$measure <- factor(differences$measure, levels = unique(differences$measure))
  result <- ggplot2::ggplot(differences, ggplot2::aes(x = estimate, y = label)) +
    ggplot2::geom_vline(xintercept = 0, color = "grey60") +
    ggplot2::geom_segment(ggplot2::aes(x = lower, xend = upper, yend = label), color = "grey55") +
    ggplot2::geom_point(size = 2.2, color = "#2a78d6") +
    ggplot2::facet_wrap(~measure, scales = "free_x") +
    ggplot2::labs(x = "estimate and 95% confidence interval", y = NULL, title = title) +
    generate_theme()
  return(result)
}
##########################################################################################
# PLOT BIG FIVE
##########################################################################################
#' @title Plot Big Five
#' @description Plots the correlations of the scales with the Big Five as a heat map.
#' @param big_five data frame from \code{compute_big_five()}
#' @param title title of the plot
#' @return ggplot; the number after each scale is the share of its variance that the five domains explain together
#' @noRd
#' @examples
#' inventory <- compute_inventory(
#'   data = df_escs, key = key, scales = scales, inventory = "bisbas"
#' )
#' big_five <- compute_big_five(
#'   inventory = inventory, data = df_escs, key = key, scales = scales
#' )
#' plot_big_five(big_five = big_five)
plot_big_five <- function(big_five, title = "Correlations with the Big Five") {
  r <- as.matrix(big_five[, !names(big_five) %in% c("domain", "label", "r_squared", "shared")])
  rownames(r) <- paste0(big_five$label, " (", format_decimal(big_five$r_squared), ")")
  grouped <- length(unique(big_five$domain)) > 1 && any(big_five$domain != big_five$label)
  groups <- if (grouped) big_five$domain
  result <- plot_loadings(loadings = r, groups = groups, title = title, threshold = 0.2, name = "r") +
    ggplot2::labs(subtitle = "In brackets: share of the scale's variance that the five domains explain together")
  return(result)
}
##########################################################################################
# FORMAT DECIMAL
##########################################################################################
#' @title Format decimal
#' @description Writes correlations and other numbers below one with two decimals and without the zero before the point.
#' @param x numeric vector
#' @param digits number of decimals
#' @return character vector
#' @noRd
#' @examples
#' format_decimal(x = c(0.5, -0.123, 1))
format_decimal <- function(x, digits = 2) {
  result <- sub("^(-?)0\\.", "\\1.", sprintf("%.*f", digits, x))
  result <- ifelse(as.numeric(result) == 0, sub("^-", "", result), result)
  return(result)
}
##########################################################################################
# FORMAT COUNT
##########################################################################################
#' @title Format count
#' @description Counts how many cases meet a condition, for a sentence.
#' @param x logical vector
#' @return string, such as "all 20" or "99 of the 100"
#' @noRd
#' @examples
#' format_count(x = c(TRUE, TRUE, FALSE))
format_count <- function(x) {
  result <- if (all(x)) paste("all", length(x)) else paste(sum(x), "of the", length(x))
  return(result)
}
##########################################################################################
# FORMAT LABEL
##########################################################################################
#' @title Format label
#' @description Breaks the long names of scales into lines, so that they fit next to each other under a plot.
#' @param x character vector
#' @return character vector with line breaks
#' @noRd
#' @examples
#' format_label(x = c("Conscientiousness", "Emotional Stability", "Openness"))
format_label <- function(x) {
  result <- gsub("[ /]", "\n", x)
  result <- gsub("([A-Za-z]{8,})ness\\b", "\\1-\nness", result)
  return(result)
}
##########################################################################################
# FORMAT LIST
##########################################################################################
#' @title Format list
#' @description Joins words into a list for a sentence.
#' @param x character vector
#' @return string, such as "Anxiety, Anger and Trust"
#' @noRd
#' @examples
#' format_list(x = c("Anxiety", "Anger", "Trust"))
format_list <- function(x) {
  if (length(x) < 2) {
    return(paste(x))
  }
  result <- paste(paste(utils::head(x, -1), collapse = ", "), "and", utils::tail(x, 1))
  return(result)
}
##########################################################################################
# FORMAT RANGE
##########################################################################################
#' @title Format range
#' @description Writes the smallest and the largest of some numbers for a sentence.
#' @param x numeric vector; missing values are left out
#' @param digits number of decimals
#' @return string, such as ".68 to .84"
#' @noRd
#' @examples
#' format_range(x = c(0.84, 0.79, 0.77, 0.68))
format_range <- function(x, digits = 2) {
  result <- paste(format_decimal(range(x, na.rm = TRUE), digits = digits), collapse = " to ")
  return(result)
}
##########################################################################################
# GENERATE ITEM TABLE
##########################################################################################
#' @title Generate item table
#' @description Generates the table of the items of an inventory with their scale and direction.
#' @param inventory list from \code{compute_inventory()}
#' @return table from \code{knitr::kable()} with one row per item
#' @importFrom knitr kable
#' @noRd
#' @examples
#' inventory <- compute_inventory(
#'   data = df_escs, key = key, scales = scales, inventory = "bisbas"
#' )
#' generate_item_table(inventory = inventory)
generate_item_table <- function(inventory) {
  key <- inventory$key
  table <- data.frame(
    Group = key$domain, Scale = key$label, Key = ifelse(key$key == 1, "+", "-"), Item = key$text
  )
  if (length(unique(key$domain)) == 1 || all(key$domain == key$label)) {
    table$Group <- NULL
  }
  result <- knitr::kable(table, row.names = FALSE)
  return(result)
}
##########################################################################################
# GENERATE NUMBER TABLE
##########################################################################################
#' @title Generate number table
#' @description Generates a table of correlations and other numbers below one.
#' @param values data frame; its numeric columns are written with two decimals, except whole numbers
#' @param headers names of the columns in the table
#' @return table from \code{knitr::kable()}
#' @importFrom knitr kable
#' @noRd
#' @examples
#' values <- data.frame(
#'   scale = c("Drive", "Anxiety"), items = c(10L, 10L), alpha = c(0.77, 0.84)
#' )
#' generate_number_table(values = values, headers = c("Scale", "Items", "Alpha"))
generate_number_table <- function(values, headers = names(values)) {
  numbers <- vapply(values, is.numeric, logical(1))
  decimals <- vapply(values, function(x) is.numeric(x) && any(x %% 1 != 0, na.rm = TRUE), logical(1))
  values[decimals] <- lapply(values[decimals], format_decimal)
  result <- knitr::kable(
    values,
    row.names = FALSE, align = ifelse(numbers, "r", "l"), col.names = headers,
    format.args = list(big.mark = ",")
  )
  return(result)
}
##########################################################################################
# GENERATE WEAK ITEM TABLE
##########################################################################################
#' @title Generate weak item table
#' @description Generates the table of the items that fit their scale least.
#' @param items data frame from \code{compute_items()}
#' @param rows number of items to show
#' @return table from \code{knitr::kable()} with the items in the order of their correlation with their own scale
#' @importFrom knitr kable
#' @noRd
#' @examples
#' inventory <- compute_inventory(
#'   data = df_escs, key = key, scales = scales, inventory = "bisbas"
#' )
#' generate_weak_item_table(items = compute_items(inventory = inventory))
generate_weak_item_table <- function(items, rows = 5) {
  weak <- utils::head(items[order(items$own), ], rows)
  table <- data.frame(
    Item = weak$text, Scale = weak$label, r = format_decimal(weak$own),
    Closest = weak$nearest, r_closest = format_decimal(weak$other)
  )
  result <- knitr::kable(
    table,
    row.names = FALSE, align = "llrlr",
    col.names = c("Item", "Its scale", "r with the rest of it", "Closest other scale", "r with that scale")
  )
  return(result)
}
##########################################################################################
# GENERATE RELIABILITY TABLE
##########################################################################################
#' @title Generate reliability table
#' @description Generates the table of the reliability of the scales with the published values.
#' @param reliability data frame from \code{compute_reliability()}
#' @param r_header header of the column with the published correlation
#' @return table from \code{knitr::kable()} with one row per scale; columns without any value are left out
#' @importFrom knitr kable
#' @noRd
#' @examples
#' inventory <- compute_inventory(
#'   data = df_escs, key = key, scales = scales, inventory = "bisbas"
#' )
#' reliability <- compute_reliability(inventory = inventory)
#' generate_reliability_table(reliability = reliability)
generate_reliability_table <- function(reliability, r_header = "r with original") {
  numbers <- c("alpha", "omega", "published", "original_alpha", "r_original", "r_corrected")
  headers <- c("Alpha", "Omega", "Published alpha", "Original alpha", r_header, "Corrected r")
  table <- data.frame(Scale = reliability$label, Items = reliability$items)
  same <- is.na(reliability$original) | reliability$original %in% c("", reliability$label)
  for (i in seq_along(numbers)) {
    if (numbers[i] == "original_alpha" && !all(same)) {
      table[["Original scale"]] <- ifelse(same, reliability$label, reliability$original)
    }
    values <- reliability[[numbers[i]]]
    if (!all(is.na(values))) {
      table[[headers[i]]] <- ifelse(is.na(values), "", format_decimal(values))
    }
  }
  align <- ifelse(names(table) %in% c("Scale", "Original scale"), "l", "r")
  result <- knitr::kable(table, row.names = FALSE, align = align)
  return(result)
}
##########################################################################################
# GENERATE FIT TABLE
##########################################################################################
#' @title Generate fit table
#' @description Generates the table of the fit of the models with one factor, two factors and so on.
#' @param dimensions list from \code{compute_dimensions()}
#' @return table from \code{knitr::kable()} with one row per number of factors
#' @importFrom knitr kable
#' @noRd
#' @examples
#' inventory <- compute_inventory(
#'   data = df_escs, key = key, scales = scales, inventory = "jpi"
#' )
#' generate_fit_table(dimensions = compute_dimensions(scores = inventory$scores))
generate_fit_table <- function(dimensions) {
  fits <- dimensions$fits
  table <- data.frame(
    factors = fits$factors, tli = format_decimal(fits$tli), rmsea = format_decimal(fits$rmsea, digits = 3),
    bic = round(fits$bic)
  )
  result <- knitr::kable(
    table,
    row.names = FALSE, align = "rrrr", col.names = c("Factors", "TLI", "RMSEA", "BIC"),
    format.args = list(big.mark = ",")
  )
  return(result)
}
##########################################################################################
# GENERATE CFA TABLE
##########################################################################################
#' @title Generate CFA table
#' @description Generates the table that compares the fit of confirmatory models.
#' @param models named list of lists from \code{compute_cfa()}
#' @return table from \code{knitr::kable()} with one row per model
#' @importFrom knitr kable
#' @noRd
#' @examples
#' inventory <- compute_inventory(
#'   data = df_escs, key = key, scales = scales, inventory = "bisbas"
#' )
#' codes <- split(inventory$key$code, inventory$key$label)
#' models <- list(
#'   `One factor` = compute_cfa(
#'     inventory = inventory, factors = list(all = unlist(codes))
#'   ),
#'   `Four factors` = compute_cfa(inventory = inventory, factors = codes)
#' )
#' generate_cfa_table(models = models)
generate_cfa_table <- function(models) {
  fits <- as.data.frame(do.call(rbind, lapply(models, function(model) model$fit)))
  table <- data.frame(
    model = names(models), cfi = format_decimal(fits$cfi), tli = format_decimal(fits$tli),
    rmsea = format_decimal(fits$rmsea, digits = 3), srmr = format_decimal(fits$srmr, digits = 3),
    bic = round(fits$bic)
  )
  result <- knitr::kable(
    table,
    row.names = FALSE, align = "lrrrrr", col.names = c("Model", "CFI", "TLI", "RMSEA", "SRMR", "BIC"),
    format.args = list(big.mark = ",")
  )
  return(result)
}
##########################################################################################
# GENERATE SUMMARY TABLE
##########################################################################################
#' @title Generate summary table
#' @description Generates the table at the end of a page.
#' @param ... results as strings, each named after its evidence
#' @return table from \code{knitr::kable()} with one row per result
#' @importFrom knitr kable
#' @noRd
#' @examples
#' generate_summary_table(
#'   `Scoring key` = "All items correlate with their scale",
#'   Reliability = "Alpha .68 to .84"
#' )
generate_summary_table <- function(...) {
  results <- c(...)
  result <- knitr::kable(
    data.frame(names(results), unname(results)),
    row.names = FALSE, col.names = c("Evidence", "Result")
  )
  return(result)
}
