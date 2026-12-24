## Functions for 07_contrasts. Every quantity is computed within a draw first
## and summarised over draws last. Values are held as matrices with one row per
## draw and one column per key (region x period x age group x outcome).

## Quantiles as quantile(type = 7), without its per-call overhead
fast_quantile <- function(x, probs) {
  x <- sort(x)
  h <- (length(x) - 1) * probs + 1
  lo <- floor(h)
  hi <- pmin(lo + 1, length(x))
  x[lo] + (h - lo) * (x[hi] - x[lo])
}

## Mean, median, 95% interval and Pr(x > null) for each column. Columns with
## any undefined draw (reference of zero in a ratio) are returned as NA: leaving
## those draws out would bias the summary.
summarise_draws <- function(m, null = NULL) {
  ok <- colSums(!is.finite(m)) == 0
  q <- matrix(NA_real_, nrow = ncol(m), ncol = 3)
  if (any(ok)) {
    q[ok, ] <- t(apply(m[, ok, drop = FALSE], 2, fast_quantile, probs = c(0.5, 0.025, 0.975)))
  }
  data.frame(mean = ifelse(ok, colMeans(m), NA_real_),
             median = q[, 1], cri_lower = q[, 2], cri_upper = q[, 3],
             pr_above_null = if (is.null(null)) NA_real_ else
               ifelse(ok, colMeans(m > null), NA_real_))
}

## One scenario's counts and peaks. Kept: England by age group, and every
## region for all ages together.
## `label` is the scenario_id stored in the run's files. It differs from `id` only
## where a scenario reuses a run made under another ID (run_label in the registry).
read_scenario <- function(id, dir, label = id) {
  x <- readRDS(file.path(dir, "per_draw_summary.rds"))
  if (!identical(unique(x$scenario_id), label)) {
    stop("runs/", id, " holds scenario ", paste(unique(x$scenario_id), collapse = ", "))
  }
  x <- x[x$region == "england" | x$age_group == "all", ]
  key <- paste(x$region, x$period, x$age_group, x$outcome, sep = "|")
  first <- !duplicated(key)
  keys <- x[first, c("region", "period", "age_group", "outcome")]
  rownames(keys) <- NULL
  iterations <- sort(unique(x$iteration))
  m <- matrix(NA_real_, nrow = length(iterations), ncol = nrow(keys),
              dimnames = list(NULL, key[first]))
  if (nrow(x) != length(m)) stop(id, ": some draws or keys are missing or repeated")
  m[cbind(match(x$iteration, iterations), match(key, key[first]))] <- x$value
  if (anyNA(m)) stop(id, ": missing values in per_draw_summary.rds")

  ## Population at risk, by region and age group, from the coverage file
  cv <- readRDS(file.path(dir, "per_draw_coverage.rds"))
  pop <- cv[cv$iteration == iterations[1] & cv$dose == 1, c("region", "age_group", "population")]
  total <- aggregate(population ~ region, pop, sum)
  total$age_group <- "all"
  pop <- rbind(pop, total[, names(pop)])
  population <- pop$population[match(paste(keys$region, keys$age_group),
                                     paste(pop$region, pop$age_group))]
  stopifnot(!anyNA(population), population > 0)

  coverage_key <- paste(cv$region, cv$age_group, cv$dose)
  cv_first <- !duplicated(coverage_key)
  cm <- matrix(NA_real_, nrow = length(iterations), ncol = sum(cv_first))
  cm[cbind(match(cv$iteration, iterations), match(coverage_key, coverage_key[cv_first]))] <- cv$coverage
  coverage <- cbind(scenario_id = id,
                    cv[cv_first, c("region", "age_group", "dose", "population")],
                    summarise_draws(cm)[, 1:4], row.names = NULL)

  ## England Rt, one column per day and measure
  rt <- readRDS(file.path(dir, "per_draw_rt_england.rds"))
  days <- sort(unique(rt$day))
  rt_matrix <- function(v) {
    r <- matrix(NA_real_, length(iterations), length(days))
    r[cbind(match(rt$iteration, iterations), match(rt$day, days))] <- rt[[v]]
    r
  }
  list(id = id, values = m, keys = keys, population = population, coverage = coverage,
       draws = unique(x[, c("iteration", "posterior_row")]),
       rt = cbind(rt_matrix("eff_Rt_all"), rt_matrix("Rt_all")),
       rt_keys = data.frame(date = rep(as.Date("2019-12-31") + days, 2),
                            measure = rep(c("eff_Rt_all", "Rt_all"), each = length(days))))
}

## Paired comparisons need the same draws (posterior row and iteration; the
## seeds follow from region and iteration) and the same keys
check_paired <- function(a, b) {
  if (!isTRUE(all.equal(a$draws, b$draws, check.attributes = FALSE)) ||
      !identical(colnames(a$values), colnames(b$values)) ||
      !identical(a$rt_keys, b$rt_keys)) {
    stop("Draws of ", a$id, " and ", b$id, " are not paired")
  }
}

per_100k <- function(s) sweep(s$values, 2, s$population / 1e5, "/")

summarise_scenario <- function(s) {
  ids <- data.frame(scenario_id = s$id, reference_id = NA_character_,
                    is_reference = NA, is_same_rule = NA)
  rbind(cbind(ids, s$keys, measure = "value", summarise_draws(s$values), ratio_of_means = NA_real_),
        cbind(ids, s$keys, measure = "per_100k", summarise_draws(per_100k(s)), ratio_of_means = NA_real_))
}

## Contrast of scenario a with reference b, paired by draw. pr_above_null is
## the probability that the scenario is above the reference (difference > 0,
## ratio > 1). ratio_of_means is defined even when some draws of the reference
## are zero (e.g. deaths in children).
summarise_contrast <- function(a, b, is_reference, is_same_rule) {
  check_paired(a, b)
  ids <- data.frame(scenario_id = a$id, reference_id = b$id,
                    is_reference = is_reference, is_same_rule = is_same_rule)
  ra <- per_100k(a)
  rb <- per_100k(b)
  part <- function(measure, m, null, ratio_of_means = NA_real_) {
    cbind(ids, a$keys, measure = measure, summarise_draws(m, null), ratio_of_means = ratio_of_means)
  }
  ratio <- a$values / b$values
  means <- colMeans(a$values) / colMeans(b$values)
  means_rate <- colMeans(ra) / colMeans(rb)
  rbind(part("difference", a$values - b$values, 0),
        part("pct_change", 100 * (ratio - 1), 0),
        part("ratio", ratio, 1, means),
        part("difference_per_100k", ra - rb, 0),
        part("ratio_per_100k", ra / rb, 1, means_rate))
}

## Decomposition of A2_central - A1 as a chain of paired differences (revision
## plan, Module B). Until B3 (size only) has run, size and composition are one
## link. The last link compares the JCVI queue with the observed allocation, so
## it contains the queue's own error, B1 - A1, reported next to it (D-004 item 4).
decomposition_links <- function(available) {
  links <- list(
    size = c("B3", "A1"),
    age_composition = c("A2_scaled_by_age", "B3"),
    size_and_composition = c("A2_scaled_by_age", "A1"),
    vaccine_supply_and_timing = c("A2_central", "A2_scaled_by_age"),
    total_vs_observed_2020 = c("A2_central", "A1"),
    allocation_rule_error = c("B1", "A1"),
    total_same_rule = c("A2_central", "B1"))
  links[vapply(links, function(l) all(l %in% available), TRUE)]
}

decompose <- function(runs) {
  links <- decomposition_links(names(runs))
  total <- if ("total_vs_observed_2020" %in% names(links)) {
    colMeans(runs$A2_central$values - runs$A1$values)
  }
  do.call(rbind, lapply(names(links), function(l) {
    a <- runs[[links[[l]][1]]]
    b <- runs[[links[[l]][2]]]
    check_paired(a, b)
    d <- a$values - b$values
    cbind(link = l, scenario_id = a$id, reference_id = b$id, a$keys, summarise_draws(d, 0),
          pct_of_total = if (is.null(total)) NA_real_ else ifelse(total == 0, NA_real_, 100 * colMeans(d) / total))
  }))
}

## Shapley values of the three factors behind A2_central - A1 (D-011): population
## size, age structure, vaccine supply and timing. A factor's value is its
## marginal contribution averaged over the six orders in which the factors can be
## switched on, computed within each draw. The eight corners say which factors are
## on. The vaccine factor alone is B1: total supply scaling is 1 in 2020. A1 - B1,
## which turns the total into the same-rule excess, is added afterwards by whoever
## needs it and is not a factor here.
shapley_corners <- c(none = "A1", size = "B3", age = "B6", vaccine = "B1",
                     "size+age" = "A2_scaled_by_age", "size+vaccine" = "B7",
                     "age+vaccine" = "B8", "size+age+vaccine" = "A2_central")
shapley_orders <- list(c("size", "age", "vaccine"), c("size", "vaccine", "age"),
                       c("age", "size", "vaccine"), c("age", "vaccine", "size"),
                       c("vaccine", "size", "age"), c("vaccine", "age", "size"))

## Returns the Shapley value of each factor (order = "shapley"), its marginal
## contribution in each order (order = "size > age > vaccine" and so on; the
## first is the chain in decompose()), and the total
shapley_decomposition <- function(runs) {
  if (!all(shapley_corners %in% names(runs))) return(NULL)
  ## Every corner must hold the same draws, each from the same posterior row
  for (id in shapley_corners) {
    d <- runs[[id]]$draws
    if (is.null(d) || nrow(d) != nrow(runs$A1$draws) ||
        nrow(runs[[id]]$values) != nrow(d) ||
        !all(d$iteration == runs$A1$draws$iteration) ||
        !all(d$posterior_row == runs$A1$draws$posterior_row)) {
      stop("Shapley corner ", id, " does not hold the same draws as A1")
    }
    check_paired(runs[[id]], runs$A1)
  }
  factors <- shapley_orders[[1]]
  corner <- function(on) {
    name <- if (length(on) == 0) "none" else paste(factors[factors %in% on], collapse = "+")
    runs[[shapley_corners[[name]]]]$values
  }
  total <- corner(factors) - corner(character())
  ## Summed over the orders first and divided last, so that the counts stay whole
  ## numbers and the check below is exact
  value <- lapply(setNames(factors, factors), function(f) 0 * total)
  out <- function(m, factor, order) {
    cbind(factor = factor, order = order, runs$A1$keys, summarise_draws(m, 0))
  }
  rows <- list()
  for (o in shapley_orders) {
    for (i in seq_along(o)) {
      m <- corner(o[seq_len(i)]) - corner(o[seq_len(i - 1)])
      value[[o[i]]] <- value[[o[i]]] + m
      rows <- c(rows, list(out(m, o[i], paste(o, collapse = " > "))))
    }
  }
  ## The values must add up to A2_central - A1 in every draw
  if (!all(Reduce(`+`, value) == length(shapley_orders) * total)) {
    stop("Shapley values do not sum to A2_central - A1 in every draw")
  }
  value <- lapply(value, `/`, length(shapley_orders))
  do.call(rbind, c(lapply(factors, function(f) out(value[[f]], f, "shapley")),
                   list(out(total, "total", "shapley")), rows))
}

## Each factor's share of the total, in %, as a ratio of means: a share taken
## within each draw is unstable when the excess is small. No interval, and blank
## where the interval of the total includes 0 (as dynamic_share in 08).
shapley_shares <- function(shapley) {
  x <- shapley[shapley$order == "shapley", ]
  total <- x[x$factor == "total", ]
  x <- x[x$factor != "total", ]
  key <- function(d) paste(d$region, d$period, d$age_group, d$outcome)
  total <- total[match(key(x), key(total)), ]
  clear <- total$cri_lower > 0 | total$cri_upper < 0
  data.frame(x[c("factor", "region", "period", "age_group", "outcome")],
             share_ratio_of_means = ifelse(clear, 100 * x$mean / total$mean, NA_real_),
             row.names = NULL)
}

## Module C in the 2047 population: supply (historic S1, scaled S2) x allocation
## (JCVI queue Q1, under-50s ahead of 50-69s Q2). Paired differences; the interaction
## is how much larger the effect of the order is under historic than scaled supply.
module_c_factorial <- function(runs) {
  cells <- c(S1Q1 = "C1", S1Q2 = "C2", S2Q1 = "A2_central", S2Q2 = "C3")
  if (!all(cells %in% names(runs))) return(NULL)
  for (id in cells[-1]) check_paired(runs[[id]], runs[[cells[1]]])
  v <- lapply(cells, function(id) runs[[id]]$values)
  effects <- list(
    order_under_historic_supply = v$S1Q2 - v$S1Q1,
    order_under_scaled_supply = v$S2Q2 - v$S2Q1,
    historic_supply_under_jcvi = v$S1Q1 - v$S2Q1,
    historic_supply_under_younger_first = v$S1Q2 - v$S2Q2,
    interaction = (v$S1Q2 - v$S1Q1) - (v$S2Q2 - v$S2Q1))
  labels <- c("C2 - C1", "C3 - A2_central", "C1 - A2_central", "C2 - C3",
              "(C2 - C1) - (C3 - A2_central)")
  do.call(rbind, lapply(seq_along(effects), function(i) {
    cbind(effect = names(effects)[i], scenarios = labels[i], runs[[cells[1]]]$keys,
          summarise_draws(effects[[i]], 0))
  }))
}

## Vaccine supply in the 2047 population, oldest first (D-012): the share, in %, of
## the extra burden under the 2020-22 doses (C1 - B1) that a larger supply removes.
## The ratio of means is always given where the excess is clear; the interval, from
## the share within each draw, only where the excess is positive in every draw.
supply_shares <- function(runs) {
  if (!all(c("B1", "C1") %in% names(runs))) return(NULL)
  ids <- intersect(c("A2_central", "C7", "C5", "C9"), names(runs))
  check_paired(runs$C1, runs$B1)
  excess <- runs$C1$values - runs$B1$values
  clear <- summarise_draws(excess)$cri_lower > 0
  positive <- colSums(excess <= 0) == 0
  do.call(rbind, lapply(ids, function(id) {
    check_paired(runs[[id]], runs$C1)
    removed <- runs$C1$values - runs[[id]]$values
    share <- 100 * removed / excess
    share[, !positive] <- NA_real_
    cbind(scenario_id = id, runs$C1$keys,
          share_ratio_of_means = ifelse(clear, 100 * colMeans(removed) / colMeans(excess), NA_real_),
          summarise_draws(share)[c("mean", "median", "cri_lower", "cri_upper")])
  }))
}

summarise_rt <- function(a, b = NULL, is_reference = NA, is_same_rule = NA) {
  m <- a$rt
  if (!is.null(b)) {
    check_paired(a, b)
    m <- a$rt - b$rt
  }
  cbind(scenario_id = a$id, reference_id = if (is.null(b)) NA_character_ else b$id,
        is_reference = is_reference, is_same_rule = is_same_rule, a$rt_keys,
        type = if (is.null(b)) "value" else "difference",
        summarise_draws(m, if (is.null(b)) NULL else 0))
}
