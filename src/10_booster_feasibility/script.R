## B2: are the scheduled boosters feasible? (revision plan, Module B; R1.3;
## Errors row 14; D-006). Checks on the schedules built by 02_parameters, by
## region and age band:
##  1. Roll-over. The model gives a booster only to people who have had dose 2;
##     a booster scheduled when nobody in the age band is eligible waits.
##     Columns rolled_over_*.
##  2. Interval. Real policy also asked for a minimum time since dose 2, which
##     the model itself does not enforce. Columns early_* and
##     delay_*: boosters given earlier than policy allowed, and the delay if the
##     interval were enforced within each age band.
##  3. Boosters supplied but never given, by 24 February 2022 (all ages only):
##       undelivered_stuck        (a) scheduled for an age band in which nobody
##                                eligible is left (= rolled_over_at_end)
##       undelivered_no_demand    (b) supplied but never scheduled, because no
##                                group had willing, eligible people left
##                                (differences of a few tens are rounding)
##     (b) is split by cause. The minimum interval is the main reason why the
##     younger-first totals are higher than under the rules before D-006:
##       no_demand_due_to_interval   would have been given without the interval
##       no_demand_without_interval  unused in any case: the people left had no
##                                   dose 2, or their group was at its ceiling
##     and the dose-2 recipients without a booster at the end, by whether the
##     minimum interval had passed (unboosted_interval_passed: their group is at
##     its uptake ceiling) or not (unboosted_too_recent).
## People are boosted in the order in which they had dose 2, the most
## favourable assumption: early_* is therefore a lower bound.
## Output: booster_feasibility.csv

scenarios <- read.csv("scenarios.csv", stringsAsFactors = FALSE, na.strings = "")
scenarios <- scenarios[scenarios$vaccine_supply != "none", ]
age_bands <- c(paste0(seq(0, 75, 5), "-", seq(4, 79, 5)), "80+")

## Minimum days between dose 2 and booster in England: 6 months from the start
## of the programme, 3 months from 29 November 2021 (JCVI advice; D-006).
## https://www.gov.uk/government/news/all-adults-to-be-offered-covid-19-boosters-by-end-of-january
## Same values as in 02_parameters/R/schedule.R
interval_days <- c(182, 91)
interval_change <- as.Date("2021-11-29")

## Give `wanted` doses per day to a pool with cumulative size `eligible`;
## doses that find nobody eligible wait and go out as soon as possible
deliver <- function(wanted, eligible) {
  given <- numeric(length(wanted))
  waiting <- numeric(length(wanted))
  total <- 0
  queue <- 0
  for (t in seq_along(wanted)) {
    queue <- queue + wanted[t]
    given[t] <- max(0, min(queue, eligible[t] - total))
    total <- total + given[t]
    queue <- queue - given[t]
    waiting[t] <- queue
  }
  list(given = given, waiting = waiting)
}

## Doses that had to wait at least a day: first in, first out
n_waited <- function(wanted, waiting) {
  sum(pmin(wanted, waiting))
}

one_band <- function(dose2, booster, date) {
  given_by <- function(lag) {
    k <- seq_along(dose2) - lag
    ifelse(k >= 1, cumsum(dose2)[pmax(k, 1)], 0)
  }
  roll <- deliver(booster, cumsum(dose2))
  eligible <- ifelse(date < interval_change, given_by(interval_days[1]), given_by(interval_days[2]))
  policy <- deliver(booster, eligible)
  ## Interval of each booster: the k-th booster goes to the k-th dose-2 recipient
  n <- round(sum(booster))
  interval <- integer(0)
  minimum <- integer(0)
  if (n > 0) {
    day2 <- findInterval(seq_len(n) - 0.5, cumsum(dose2)) + 1
    day3 <- findInterval(seq_len(n) - 0.5, cumsum(booster)) + 1
    interval <- day3 - day2
    minimum <- ifelse(date[pmin(day3, length(date))] < interval_change, interval_days[1], interval_days[2])
  }
  list(counts = c(boosters = sum(booster),
                  rolled_over_doses = n_waited(booster, roll$waiting),
                  rolled_over_max_waiting = max(roll$waiting),
                  rolled_over_at_end = tail(roll$waiting, 1),
                  early_doses = sum(interval < minimum),
                  early_under_91_days = sum(interval < 91),
                  delay_dose_days = sum(policy$waiting),
                  delay_at_end = tail(policy$waiting, 1),
                  unboosted_interval_passed =
                    max(0, tail(eligible, 1) - sum(booster)),
                  unboosted_too_recent =
                    sum(dose2) - max(tail(eligible, 1), min(sum(booster), sum(dose2)))),
       interval = interval)
}

out <- list()
for (id in scenarios$scenario_id) {
  base <- readRDS(file.path("runs", id, "parameters_base.rds"))
  regions <- names(base)
  stopifnot(length(regions) == 7)
  ## Booster totals by region, written by 02_parameters
  totals <- read.csv(file.path("runs", id, "booster_allocation.csv"), row.names = "region")
  totals <- t(totals[regions, c("supplied", "allocated_without_interval")])
  bands <- list()
  for (r in regions) {
    s <- base[[r]]$vaccine_schedule
    date <- as.Date("2019-12-31") + s$date + seq_len(dim(s$doses)[3]) - 1
    stopifnot(dim(s$doses)[1] == 19, dim(s$doses)[2] == 3,
              sum(s$doses[18:19, , ]) == 0) # no doses to the empty care-home groups
    for (a in 1:17) bands[[paste(r, a)]] <- one_band(s$doses[a, 2, ], s$doses[a, 3, ], date)
  }
  ## Rows: England by age and for all ages; regions for all ages
  row <- function(region, age_group, keys) {
    b <- bands[keys]
    counts <- Reduce(`+`, lapply(b, `[[`, "counts"))
    interval <- unlist(lapply(b, `[[`, "interval"), use.names = FALSE)
    total <- if (age_group != "all") c(NA_real_, NA_real_) else
      rowSums(totals[, if (region == "england") regions else region, drop = FALSE])
    data.frame(scenario_id = id, region = region, age_group = age_group,
               boosters_supplied = total[[1]],
               undelivered_stuck = counts[["rolled_over_at_end"]],
               undelivered_no_demand = total[[1]] - counts[["boosters"]],
               no_demand_without_interval = total[[1]] - total[[2]],
               no_demand_due_to_interval = total[[2]] - counts[["boosters"]],
               t(counts),
               rolled_over_pct = 100 * counts[["rolled_over_doses"]] / counts[["boosters"]],
               early_pct = 100 * counts[["early_doses"]] / counts[["boosters"]],
               early_under_91_days_pct = 100 * counts[["early_under_91_days"]] / counts[["boosters"]],
               delay_mean_days = counts[["delay_dose_days"]] / counts[["boosters"]],
               interval_median_days = if (length(interval)) median(interval) else NA_real_,
               interval_p05_days = if (length(interval)) quantile(interval, 0.05, names = FALSE) else NA_real_)
  }
  out[[id]] <- rbind(
    row("england", "all", names(bands)),
    do.call(rbind, lapply(1:17, function(a) row("england", age_bands[a], paste(regions, a)))),
    do.call(rbind, lapply(regions, function(r) row(r, "all", paste(r, 1:17)))))
}
out <- do.call(rbind, out)
out[] <- lapply(out, function(x) if (is.numeric(x)) ifelse(is.nan(x), NA, x) else x)
write.csv(out, "booster_feasibility.csv", row.names = FALSE, na = "")
