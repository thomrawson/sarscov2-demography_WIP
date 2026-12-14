## Monte Carlo check (revision plan, codebase change 4; D-004 point 1).
##
## Compares the new 2,000-iteration runs of A1 and A2_scaled_by_age with the
## submitted 50,000-iteration runs of the same scenarios, using the parsed
## outputs (06_parsed_simulations: daily mean and 95% interval for England and
## each region). Only daily summaries survive from the 50,000-iteration runs,
## so cumulative intervals cannot be compared; cumulative means can (the sum
## of daily means is the mean of the cumulative total).
##
## Criteria (plan, change 4): means differ by under 1%; interval edges by
## under 2%. Checked on:
##   - cumulative means (sum of daily means) of admissions, hospital deaths,
##     community deaths, all deaths and symptomatic cases;
##   - peak of the daily mean for general and ICU beds and admissions;
##   - the 95% interval edges on the day of that peak.
## The spread of daily interval-edge differences over the epidemic (days where
## the mean is at least 10% of its peak) is reported for information.
##
## Usage, from the repo root, after copying the BMRC 06 runs into draft/:
##   Rscript analysis/mc_check.R                 # finds the newest 2,000-iteration runs
##   Rscript analysis/mc_check.R <06 id A1> <06 id A2_scaled_by_age>
## Writes handoff/mc_check_summary.csv and handoff/mc_check_daily_edges.csv.

args <- commandArgs(trailingOnly = TRUE)

## Submitted 50,000-iteration runs (submission_orderly_ids.txt, Fig 4 table)
reference_ids <- c(A1 = "20260630-043809-1a10d56c",
                   A2_scaled_by_age = "20260629-180839-9900efd8")
## Same scenarios in the revision's arguments
scenario_pars <- list(
  A1 = list(population_assumptions = "rtm_baseline", population_year = 2019,
            vaccine_supply = "observed", vaccine_allocation = "observed"),
  A2_scaled_by_age = list(population_assumptions = "ONS_NHS_region_principal",
                          population_year = 2047, vaccine_supply = "scaled_by_age",
                          vaccine_allocation = "observed"))

run_dir <- function(id) {
  d <- file.path(c("draft", "archive"), "06_parsed_simulations", id)
  d <- d[dir.exists(d)]
  if (length(d) == 0) stop("06_parsed_simulations run not found in draft/ or archive/: ", id)
  d[1]
}
run_parameters <- function(dir) readRDS(file.path(dir, "orderly_run.rds"))$meta$parameters

## Find the newest 06 run with 2,000 iterations and the scenario's arguments
find_new_run <- function(scenario) {
  dirs <- list.dirs(file.path("draft", "06_parsed_simulations"), recursive = FALSE)
  dirs <- dirs[file.exists(file.path(dirs, "orderly_run.rds"))]
  want <- c(scenario_pars[[scenario]], param_iterations = 2000,
            contact_assumptions = "polymod", severity_assumptions = "covid_fit",
            assumptions = "central", deterministic = FALSE)
  ok <- vapply(dirs, function(d) {
    p <- run_parameters(d)
    all(names(want) %in% names(p)) &&
      all(vapply(names(want), function(k) identical(as.character(p[[k]]), as.character(want[[k]])), TRUE))
  }, TRUE)
  if (!any(ok)) stop("No 2,000-iteration 06 run found for ", scenario)
  basename(sort(dirs[ok], decreasing = TRUE)[1]) # ids start with a timestamp
}

new_ids <- if (length(args) == 2) setNames(args, names(reference_ids)) else
  vapply(names(reference_ids), find_new_run, "")
for (s in names(new_ids)) {
  p <- run_parameters(run_dir(new_ids[[s]]))
  if (as.numeric(p$param_iterations) != 2000) warning(new_ids[[s]], " has ", p$param_iterations, " iterations, not 2,000")
  message(sprintf("%s: new %s (2,000) vs submitted %s (50,000)", s, new_ids[[s]], reference_ids[[s]]))
}

## time is rounded: in 04 the England time row is a population-weighted mean
## of the regional ones, so some days are stored as e.g. 4.9999999
load_run <- function(id) {
  x <- readRDS(file.path(run_dir(id), "combined_output_dataframe.rds"))
  x$time <- round(x$time)
  x
}

## Daily series used; all deaths = hospital + community + care homes
cumulative_outputs <- list(admissions = "total_hospitalisations",
                           hospital_deaths = "deaths_hosp_inc",
                           community_deaths = c("deaths_comm_inc", "deaths_carehomes_inc"),
                           all_deaths = c("deaths_hosp_inc", "deaths_comm_inc", "deaths_carehomes_inc"),
                           symptomatic_cases = "sympt_cases_inc")
peak_outputs <- c(general_beds = "general", icu_beds = "icu",
                  admissions_daily = "total_hospitalisations")

compare_scenario <- function(scenario) {
  new <- load_run(new_ids[[scenario]])
  ref <- load_run(reference_ids[[scenario]])
  regions <- intersect(unique(new$region), unique(ref$region))
  rows <- list()
  for (r in regions) {
    n <- new[new$region == r, ]; f <- ref[ref$region == r, ]
    for (o in names(cumulative_outputs)) {
      types <- cumulative_outputs[[o]]
      a <- sum(n$mean[n$output_type %in% types]); b <- sum(f$mean[f$output_type %in% types])
      rows[[length(rows) + 1]] <- data.frame(
        scenario = scenario, region = r, measure = "cumulative_mean", outcome = o,
        new_2000 = a, submitted_50000 = b, criterion_pct = 1)
    }
    for (o in names(peak_outputs)) {
      nn <- n[n$output_type == peak_outputs[[o]], ]; ff <- f[f$output_type == peak_outputs[[o]], ]
      ff <- ff[match(nn$time, ff$time), ]
      k <- which.max(ff$mean) # peak day of the submitted mean
      rows[[length(rows) + 1]] <- data.frame(
        scenario = scenario, region = r,
        measure = c("peak_mean", "peak_day_cri_lower", "peak_day_cri_upper"),
        outcome = o,
        new_2000 = c(max(nn$mean), nn$cri_lower[k], nn$cri_upper[k]),
        submitted_50000 = c(max(ff$mean), ff$cri_lower[k], ff$cri_upper[k]),
        criterion_pct = c(1, 2, 2))
    }
  }
  out <- do.call(rbind, rows)
  out$diff_pct <- 100 * (out$new_2000 / out$submitted_50000 - 1)
  out$pass <- abs(out$diff_pct) < out$criterion_pct
  out
}

daily_edges <- function(scenario) {
  new <- load_run(new_ids[[scenario]]); ref <- load_run(reference_ids[[scenario]])
  do.call(rbind, lapply(unname(peak_outputs), function(o) {
    do.call(rbind, lapply(intersect(unique(new$region), unique(ref$region)), function(r) {
      n <- new[new$region == r & new$output_type == o, ]
      f <- ref[ref$region == r & ref$output_type == o, ]
      f <- f[match(n$time, f$time), ]
      keep <- f$mean >= 0.1 * max(f$mean)
      d <- 100 * abs(c(n$cri_lower[keep] / f$cri_lower[keep], n$cri_upper[keep] / f$cri_upper[keep]) - 1)
      d <- d[is.finite(d)] # edges of 0 (e.g. early ICU) are left out
      if (length(d) == 0) d <- NA_real_
      data.frame(scenario = scenario, region = r, output = o, n_days = sum(keep),
                 median_abs_diff_pct = median(d), p95_abs_diff_pct = unname(quantile(d, 0.95)),
                 max_abs_diff_pct = max(d))
    }))
  }))
}

summary <- do.call(rbind, lapply(names(new_ids), compare_scenario))
summary$new_id <- new_ids[summary$scenario]
summary$submitted_id <- reference_ids[summary$scenario]
edges <- do.call(rbind, lapply(names(new_ids), daily_edges))

dir.create("handoff", showWarnings = FALSE)
write.csv(summary, "handoff/mc_check_summary.csv", row.names = FALSE)
write.csv(edges, "handoff/mc_check_daily_edges.csv", row.names = FALSE)

eng <- summary[summary$region == "england", ]
cat("\nEngland (pass = within criterion):\n")
print(data.frame(eng[, c("scenario", "measure", "outcome")],
                 new = round(eng$new_2000), submitted = round(eng$submitted_50000),
                 diff_pct = round(eng$diff_pct, 2), pass = eng$pass), row.names = FALSE)
cat(sprintf("\nAll regions: %d of %d comparisons pass (England: %d of %d).\n",
            sum(summary$pass), nrow(summary), sum(eng$pass), nrow(eng)))
cat("Written: handoff/mc_check_summary.csv, handoff/mc_check_daily_edges.csv\n")
