## Paired contrasts between scenarios (revision plan, codebase changes 6-7;
## D-004). England totals and cumulative counts were already formed within each
## draw in 03 and 04; here each scenario is compared with its reference(s) draw
## by draw, and summarised over draws.
##   scenario_summaries.csv  every scenario (value, per_100k) and every contrast
##                           (difference, pct_change, ratio, per-100,000 versions):
##                           England by age group and period, regions for all ages
##   headline_contrasts.csv  contrasts for England, all ages, whole period
##   decomposition.csv       the A2_central - A1 chain, by period
##   rt_england.csv          England Rt every 7 days: values and differences
##   coverage_summary.csv    final vaccine coverage by age and dose
## is_reference marks the registry's reference_id; is_same_rule marks
## same_rule_reference_id, the headline comparison. One row can be both.

scenarios <- read.csv("scenarios.csv", stringsAsFactors = FALSE, na.strings = "")
runs <- lapply(setNames(scenarios$scenario_id, scenarios$scenario_id),
               function(id) read_scenario(id, file.path("runs", id)))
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

write.csv(rbind(do.call(rbind, lapply(runs, summarise_rt)), over_pairs(summarise_rt)),
          "rt_england.csv", row.names = FALSE, na = "")
write.csv(do.call(rbind, lapply(runs, `[[`, "coverage")),
          "coverage_summary.csv", row.names = FALSE, na = "")
