## B5: static age-standardised benchmark (revision plan, Module B; estimand 2,
## the dynamic share). For every contrast in which the population changes, the
## reference's outcomes per person by region and age are applied to the
## scenario's population, draw by draw. What this predicts is the static part
## of the excess; the rest is the dynamic part.
##   static_benchmark.csv           England by age group, regions for all ages,
##                                  by period
##   headline_static_benchmark.csv  England, all ages, by period
## Contrasts come from scenarios.csv (is_reference, is_same_rule as in
## 07_contrasts), plus A2_scaled_by_age vs B3, the age composition link of the
## decomposition.

scenarios <- read.csv("scenarios.csv", stringsAsFactors = FALSE, na.strings = "")
## run_label: the scenario_id stored in the files of a run made under another ID
## (E3U reuses the runs made as E3); blank where it is the scenario's own
run_label <- setNames(ifelse(is.na(scenarios$run_label), scenarios$scenario_id, scenarios$run_label),
                      scenarios$scenario_id)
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

pairs <- unique(rbind(
  data.frame(id = scenarios$scenario_id, ref = scenarios$reference_id),
  data.frame(id = scenarios$scenario_id, ref = scenarios$same_rule_reference_id)))
pairs <- pairs[!is.na(pairs$ref), ]
pairs <- pairs[order(match(pairs$id, scenarios$scenario_id)), ]
k <- match(pairs$id, scenarios$scenario_id)
pairs$is_reference <- !is.na(scenarios$reference_id[k]) &
  scenarios$reference_id[k] == pairs$ref
pairs$is_same_rule <- !is.na(scenarios$same_rule_reference_id[k]) &
  scenarios$same_rule_reference_id[k] == pairs$ref
pairs <- rbind(pairs, data.frame(id = "A2_scaled_by_age", ref = "B3",
                                 is_reference = FALSE, is_same_rule = FALSE))
available <- pairs$id %in% scenarios$scenario_id & pairs$ref %in% scenarios$scenario_id
if (any(!available)) {
  message("Skipped, scenario or reference not available: ",
          paste(pairs$id[!available], "vs", pairs$ref[!available], collapse = "; "))
}
pairs <- pairs[available, ]
## Only contrasts in which the population changes have a static part
population_of <- function(id) {
  i <- match(id, scenarios$scenario_id)
  paste(scenarios$population_assumptions[i], scenarios$population_year[i])
}
pairs <- pairs[population_of(pairs$id) != population_of(pairs$ref), ]

ids <- unique(c(pairs$id, pairs$ref))
runs <- lapply(setNames(ids, ids), function(id) read_counts(id, file.path("runs", id), run_label[[id]]))
stopifnot(all(vapply(runs, function(s) nrow(s$draws), 1L) == param_iterations))

benchmark <- do.call(rbind, lapply(seq_len(nrow(pairs)), function(i) {
  static_benchmark(runs[[pairs$id[i]]], runs[[pairs$ref[i]]],
                   pairs$is_reference[i], pairs$is_same_rule[i])
}))
write.csv(benchmark, "static_benchmark.csv", row.names = FALSE, na = "")
write.csv(benchmark[benchmark$region == "england" & benchmark$age_group == "all", ],
          "headline_static_benchmark.csv", row.names = FALSE, na = "")
