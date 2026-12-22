## Functions for 08_static_benchmark. Every quantity is computed within a draw
## first and summarised over draws last.

## One scenario's counts as a matrix: one row per draw, one column per region x
## age group x period x outcome. Peaks are left out: they have no age-specific
## rate to standardise.
## `label` is the scenario_id stored in the run's files (run_label in the registry).
read_counts <- function(id, dir, label = id) {
  x <- readRDS(file.path(dir, "per_draw_summary.rds"))
  if (!identical(unique(x$scenario_id), label)) {
    stop("runs/", id, " holds scenario ", paste(unique(x$scenario_id), collapse = ", "))
  }
  x <- x[x$region != "england" & x$age_group != "all", ]
  key <- paste(x$region, x$age_group, x$period, x$outcome, sep = "|")
  first <- !duplicated(key)
  keys <- x[first, c("region", "age_group", "period", "outcome")]
  rownames(keys) <- NULL
  draws <- unique(x[, c("iteration", "posterior_row")])
  draws <- draws[order(draws$iteration), ]
  m <- matrix(NA_real_, nrow = nrow(draws), ncol = nrow(keys), dimnames = list(NULL, key[first]))
  if (nrow(x) != length(m)) stop(id, ": some draws or keys are missing or repeated")
  m[cbind(match(x$iteration, draws$iteration), match(key, key[first]))] <- x$value
  if (anyNA(m)) stop(id, ": missing values in per_draw_summary.rds")

  cv <- readRDS(file.path(dir, "per_draw_coverage.rds"))
  cv <- cv[cv$iteration == draws$iteration[1] & cv$dose == 1, ]
  population <- cv$population[match(paste(keys$region, keys$age_group),
                                    paste(cv$region, cv$age_group))]
  stopifnot(!anyNA(population), population > 0)
  list(id = id, values = m, keys = keys, population = population, draws = draws)
}

## Reported totals: England by age group and for all ages, and each region for
## all ages. Returns the keys and the 0/1 matrix that sums the model columns.
reporting_totals <- function(keys) {
  groups <- list(data.frame(region = "england", keys[, c("age_group", "period", "outcome")]),
                 data.frame(region = "england", age_group = "all", keys[, c("period", "outcome")]),
                 data.frame(region = keys$region, age_group = "all", keys[, c("period", "outcome")]))
  out <- unique(do.call(rbind, groups))
  rownames(out) <- NULL
  label <- function(k) paste(k$region, k$age_group, k$period, k$outcome, sep = "|")
  add <- matrix(0, nrow = nrow(keys), ncol = nrow(out))
  for (g in groups) add[cbind(seq_len(nrow(keys)), match(label(g), label(out)))] <- 1
  list(keys = out, add = add)
}

## Mean, median and 95% interval for each column; NA if any draw is undefined
summarise_draws <- function(m) {
  ok <- colSums(!is.finite(m)) == 0
  q <- matrix(NA_real_, nrow = 3, ncol = ncol(m))
  if (any(ok)) q[, ok] <- apply(m[, ok, drop = FALSE], 2, quantile, probs = c(0.5, 0.025, 0.975))
  data.frame(mean = ifelse(ok, colMeans(m), NA_real_),
             median = q[1, ], cri_lower = q[2, ], cri_upper = q[3, ])
}

## Static benchmark for scenario a against reference b. The static count keeps
## each region and age group's outcome per person from the reference and applies
## it to the scenario's population:
##   static = sum over region, age of (reference count / reference population) x
##            scenario population
## static excess  = static - reference
## dynamic excess = simulated - static
## dynamic share  = dynamic excess / (simulated - reference), in %. It is left
## blank where the 95% interval of the simulated excess includes 0, because a
## share of an excess that may be zero has no meaning. ratio_of_means is the
## share computed from the mean excesses.
static_benchmark <- function(a, b, is_reference, is_same_rule) {
  if (!isTRUE(all.equal(a$draws, b$draws, check.attributes = FALSE)) ||
      !identical(colnames(a$values), colnames(b$values))) {
    stop("Draws of ", a$id, " and ", b$id, " are not paired")
  }
  totals <- reporting_totals(a$keys)
  reference <- b$values %*% totals$add
  simulated <- a$values %*% totals$add
  static <- sweep(b$values, 2, a$population / b$population, "*") %*% totals$add

  excess <- simulated - reference
  dynamic <- simulated - static
  excess_summary <- summarise_draws(excess)
  has_excess <- excess_summary$cri_lower > 0 | excess_summary$cri_upper < 0
  share <- 100 * dynamic / excess
  share[, !has_excess] <- NA_real_
  share_of_means <- ifelse(has_excess, 100 * colMeans(dynamic) / colMeans(excess), NA_real_)

  ids <- data.frame(scenario_id = a$id, reference_id = b$id,
                    is_reference = is_reference, is_same_rule = is_same_rule)
  part <- function(measure, s, ratio_of_means = NA_real_) {
    cbind(ids, totals$keys, measure = measure, s, ratio_of_means = ratio_of_means)
  }
  rbind(part("static_count", summarise_draws(static)),
        part("simulated_excess", excess_summary),
        part("static_excess", summarise_draws(static - reference)),
        part("dynamic_excess", summarise_draws(dynamic)),
        part("simulated_pct_change", summarise_draws(100 * (simulated / reference - 1))),
        part("static_pct_change", summarise_draws(100 * (static / reference - 1))),
        part("dynamic_share", summarise_draws(share), share_of_means))
}
