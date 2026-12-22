## Hospital occupancy on the date of each historical intervention (revision
## plan, "Where we push back": R3.2, R1.25, R1.22). Dates are change points of
## the model's transmission rate (beta_date in 02_parameters/R/baseline.R).
##   occupancy_values.csv     England: each scenario on each date, beds and beds
##                            per 100,000 (mean, 95% interval)
##   occupancy_contrasts.csv  each scenario against its reference(s): ratio of
##                            means and, for tightening measures, how many days
##                            earlier the scenario reaches the reference's
##                            occupancy per 100,000 on that date
## The inputs are daily means and intervals over draws (no daily draws are kept),
## so the ratios have no interval. "general" and "icu" are separate beds; their
## sum ("all_beds") has a mean but no interval, for the same reason.

scenarios <- read.csv("scenarios.csv", stringsAsFactors = FALSE, na.strings = "")
## run_label: the scenario_id stored in the files of a run made under another ID
## (E3U reuses the runs made as E3); blank where it is the scenario's own
run_label <- setNames(ifelse(is.na(scenarios$run_label), scenarios$scenario_id, scenarios$run_label),
                      scenarios$scenario_id)
interventions <- read.csv("interventions.csv", stringsAsFactors = FALSE)
interventions$date <- as.Date(interventions$date)
## Refuse runs on projected populations made before D-005, as in 07_contrasts
seeding_cutoff <- "20261216-203000"
used <- orderly1::orderly_run_info()$depends
used$scenario_id <- basename(dirname(used$as))
projected <- scenarios$scenario_id[scenarios$population_assumptions != "rtm_baseline"]
superseded <- unique(used[used$scenario_id %in% projected & used$id < seeding_cutoff,
                          c("scenario_id", "id")])
if (nrow(superseded) > 0) {
  stop("Superseded by D-005 (infection seeding not scaled); copy back the new runs: ",
       paste(superseded$scenario_id, superseded$id, collapse = "; "))
}
## Likewise queue-built schedules made before D-006 (booster eligibility). C1 is
## exempt: its schedule is identical under the new rule.
booster_cutoff <- "20261217-163000"
queue_built <- scenarios$scenario_id[scenarios$vaccine_allocation != "observed" &
                                       scenarios$scenario_id != "C1"]
superseded <- unique(used[used$scenario_id %in% queue_built & used$id < booster_cutoff,
                          c("scenario_id", "id")])
if (nrow(superseded) > 0) {
  stop("Superseded by D-006 (booster eligibility); copy back the new runs: ",
       paste(superseded$scenario_id, superseded$id, collapse = "; "))
}

beds <- c("general", "icu", "all_beds")
stats <- c("mean", "cri_lower", "cri_upper")

read_occupancy <- function(id) {
  x <- readRDS(file.path("runs", id, "combined_output_dataframe.rds"))
  x <- x[x$region == "england" & x$output_type %in% c("general", "icu"), ]
  x$date <- as.Date("2019-12-31") + round(x$time) # England's time is a weighted mean
  x <- x[order(x$output_type, x$date), c("date", "output_type", stats)]
  g <- x[x$output_type == "general", ]
  i <- x[x$output_type == "icu", ]
  stopifnot(identical(g$date, i$date), all(diff(g$date) == 1), !anyNA(x$mean))
  both <- data.frame(date = g$date, output_type = "all_beds", mean = g$mean + i$mean,
                     cri_lower = NA_real_, cri_upper = NA_real_)
  x <- rbind(x, both)
  cv <- readRDS(file.path("runs", id, "per_draw_coverage.rds"))
  if (!identical(unique(cv$scenario_id), run_label[[id]])) stop("runs/", id, " holds another scenario")
  population <- sum(cv$population[cv$region == "england" & cv$dose == 1 &
                                    cv$iteration == min(cv$iteration)])
  x[paste0(stats, "_per_100k")] <- x[stats] / population * 1e5
  names(x)[names(x) == "output_type"] <- "beds"
  x
}
occupancy <- lapply(setNames(scenarios$scenario_id, scenarios$scenario_id), read_occupancy)

values <- do.call(rbind, lapply(names(occupancy), function(id) {
  x <- occupancy[[id]]
  do.call(rbind, lapply(seq_len(nrow(interventions)), function(i) {
    r <- x[x$date == interventions$date[i], ]
    r <- r[match(beds, r$beds), ]
    cbind(scenario_id = id, interventions[i, ], r[setdiff(names(r), "date")], row.names = NULL)
  }))
}))
write.csv(values, "occupancy_values.csv", row.names = FALSE, na = "")

## Days by which y (daily series) reaches `level` before day `at` (an index),
## on the run of days at or above the level that contains `at`. Negative if y
## gets there only later. NA if y never does, or not within max_days.
days_earlier <- function(y, at, level, max_days = 60) {
  if (y[at] >= level) {
    below <- which(y[seq_len(at)] < level)
    lead <- if (length(below)) at - (max(below) + 1) else NA_integer_
  } else {
    above <- which(y[at:length(y)] >= level)
    lead <- if (length(above)) -(above[1] - 1) else NA_integer_
  }
  if (is.na(lead) || abs(lead) > max_days) NA_integer_ else as.integer(lead)
}

pairs <- rbind(data.frame(id = scenarios$scenario_id, ref = scenarios$reference_id),
               data.frame(id = scenarios$scenario_id, ref = scenarios$same_rule_reference_id))
pairs <- unique(pairs[!is.na(pairs$ref) & pairs$ref %in% names(occupancy), ])
pairs <- pairs[order(match(pairs$id, scenarios$scenario_id)), ]
k <- match(pairs$id, scenarios$scenario_id)
pairs$is_reference <- !is.na(scenarios$reference_id[k]) &
  scenarios$reference_id[k] == pairs$ref
pairs$is_same_rule <- !is.na(scenarios$same_rule_reference_id[k]) &
  scenarios$same_rule_reference_id[k] == pairs$ref

contrasts <- do.call(rbind, lapply(seq_len(nrow(pairs)), function(p) {
  do.call(rbind, lapply(beds, function(b) {
    s <- occupancy[[pairs$id[p]]]
    r <- occupancy[[pairs$ref[p]]]
    s <- s[s$beds == b, ]
    r <- r[r$beds == b, ]
    at <- match(interventions$date, r$date)
    stopifnot(identical(s$date, r$date), !anyNA(at))
    lead <- vapply(seq_along(at), function(i) {
      if (interventions$direction[i] != "tightening") return(NA_integer_)
      days_earlier(s$mean_per_100k, at[i], r$mean_per_100k[at[i]])
    }, 1L)
    data.frame(scenario_id = pairs$id[p], reference_id = pairs$ref[p],
               is_reference = pairs$is_reference[p], is_same_rule = pairs$is_same_rule[p],
               interventions, beds = b,
               scenario_mean = s$mean[at], reference_mean = r$mean[at],
               scenario_per_100k = s$mean_per_100k[at],
               reference_per_100k = r$mean_per_100k[at],
               ratio = s$mean[at] / r$mean[at],
               ratio_per_100k = s$mean_per_100k[at] / r$mean_per_100k[at],
               days_earlier_per_100k = lead)
  }))
}))
write.csv(contrasts, "occupancy_contrasts.csv", row.names = FALSE, na = "")
