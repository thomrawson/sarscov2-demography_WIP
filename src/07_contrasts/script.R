## Paired contrasts between scenarios (revision plan, codebase changes 6-7;
## D-004). England totals and cumulative counts were already formed within each
## draw in 03 and 04; here each scenario is compared with its reference(s) draw
## by draw, and summarised over draws.
##   scenario_summaries.csv  every scenario (value, per_100k) and every contrast
##                           (difference, pct_change, ratio, per-100,000 versions):
##                           England by age group and period, regions for all ages
##   headline_contrasts.csv  contrasts for England, all ages, whole period
##   decomposition.csv       the A2_central - A1 chain, by period
##   shapley.csv             A2_central - A1 split between size, age structure and
##                           vaccine supply/timing: order-free Shapley values and
##                           the contribution in each order (D-011), summarised
##                           from per-draw values
##   shapley_shares.csv      shares of the total, as ratios of means
##   module_c_factorial.csv  supply x allocation in the 2047 population
##   supply_shares.csv       share of the C1 - B1 excess that each larger vaccine
##                           supply removes, oldest first (D-012)
##   rt_england.csv          England Rt every 7 days: values and differences
##   coverage_summary.csv    final vaccine coverage by age and dose
## is_reference marks the registry's reference_id; is_same_rule marks
## same_rule_reference_id, the headline comparison. One row can be both; extra
## comparisons that are not in the registry (C5 vs C7) have both FALSE.

scenarios <- read.csv("scenarios.csv", stringsAsFactors = FALSE, na.strings = "")
## run_label: the scenario_id stored in the files of a run made under another ID
## (E3U reuses the runs made as E3); blank where it is the scenario's own
run_label <- setNames(ifelse(is.na(scenarios$run_label), scenarios$scenario_id, scenarios$run_label),
                      scenarios$scenario_id)
## Runs on projected populations made before D-005 used infection seeding from
## the 2020 population and are superseded: refuse them. The cut-off is on the
## 06 run's ID (a timestamp); no valid run was parsed before it.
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

runs <- lapply(setNames(scenarios$scenario_id, scenarios$scenario_id),
               function(id) read_scenario(id, file.path("runs", id), run_label[[id]]))
stopifnot(all(vapply(runs, function(s) nrow(s$draws), 1L) == param_iterations))

## Contrasts to make; those whose reference was not run are listed and skipped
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
## Module C comparisons that are not in the registry (D-012): the value of growing
## doses with the population (A2_central - C1), of having the same doses early
## (C5 - C7), and under-50s first against oldest first at each supply. The last
## under scaled supply, C3 - A2_central, is in the registry.
extra <- data.frame(id = c("A2_central", "C5", "C2", "C6", "C8", "C10"),
                    ref = c("C1", "C7", "C1", "C5", "C7", "C9"),
                    is_reference = FALSE, is_same_rule = FALSE)
pairs <- rbind(pairs, extra[extra$id %in% names(runs) & extra$ref %in% names(runs), ])
missing <- !pairs$ref %in% names(runs)
if (any(missing)) {
  message("Skipped, reference not available: ",
          paste(pairs$id[missing], "vs", pairs$ref[missing], collapse = "; "))
}
pairs <- pairs[!missing, ]
over_pairs <- function(f) {
  do.call(rbind, lapply(seq_len(nrow(pairs)), function(i) {
    f(runs[[pairs$id[i]]], runs[[pairs$ref[i]]], pairs$is_reference[i], pairs$is_same_rule[i])
  }))
}

contrasts <- over_pairs(summarise_contrast)
summaries <- rbind(do.call(rbind, lapply(runs, summarise_scenario)), contrasts)
write.csv(summaries, "scenario_summaries.csv", row.names = FALSE, na = "")

headline <- contrasts[contrasts$region == "england" & contrasts$age_group == "all" &
                        contrasts$period == "total", ]
write.csv(headline, "headline_contrasts.csv", row.names = FALSE, na = "")

decomposition <- decompose(runs)
if (is.null(decomposition)) decomposition <- data.frame(link = character())
write.csv(decomposition, "decomposition.csv", row.names = FALSE, na = "")

shapley <- shapley_decomposition(runs)
shares <- if (is.null(shapley)) data.frame(factor = character()) else shapley_shares(shapley)
if (is.null(shapley)) shapley <- data.frame(factor = character())
write.csv(shapley, "shapley.csv", row.names = FALSE, na = "")
write.csv(shares, "shapley_shares.csv", row.names = FALSE, na = "")

factorial <- module_c_factorial(runs)
if (is.null(factorial)) factorial <- data.frame(effect = character())
write.csv(factorial, "module_c_factorial.csv", row.names = FALSE, na = "")

supply <- supply_shares(runs)
if (is.null(supply)) supply <- data.frame(scenario_id = character())
write.csv(supply, "supply_shares.csv", row.names = FALSE, na = "")

write.csv(rbind(do.call(rbind, lapply(runs, summarise_rt)), over_pairs(summarise_rt)),
          "rt_england.csv", row.names = FALSE, na = "")
write.csv(do.call(rbind, lapply(runs, `[[`, "coverage")),
          "coverage_summary.csv", row.names = FALSE, na = "")
