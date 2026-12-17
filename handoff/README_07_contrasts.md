# Files from 07_contrasts, 08_static_benchmark, 09_occupancy_at_interventions and 10_booster_feasibility

File names end with the orderly ID of the task. Use the newest ID.

| ID | Scenarios | Status |
|---|---|---|
| 20261217-144222-2310f075 (07) | All 20 ready scenarios (2,000 iterations, 7 regions, D-005 seeding); adds C2 vs C1 and the Module C factorial | **Current** |
| 20261217-144600-f28e2f6a (08) | Static benchmark (B5), same 20 scenarios | **Current** |
| 20261217-150535-6913fd9d (09) | Hospital occupancy at intervention dates, same 20 scenarios | **Current** |
| 20261217-152954-3dcf4eea (10) | Booster feasibility (B2), the 18 vaccinated scenarios | **Current** |
| 20261217-135702-ce4674e0 (07) | As 144222, without C2 vs C1 and the factorial | Still valid; replaced by 144222. Its decomposition and coverage files are identical to the new ones and were not copied again |
| 20261216-183927-21862f7f | A1, A2_scaled_by_age (2,000 iterations, 7 regions) | **SUPERSEDED by D-005 (do not use the A2_scaled_by_age or contrast rows).** A2_scaled_by_age was run before infection seeding was scaled with population. A1 values remain valid |

Files:
- `07_headline_contrasts_*`: England, all ages, whole period. Start here.
- `07_decomposition_*`: links of the A2_central - A1 chain, by region, period and age (England) or all ages (regions).
- `07_coverage_summary_*`: final vaccine coverage by region, age and dose (dose 3 = booster).
- `07_module_c_factorial_*`: supply x allocation in the 2047 population: effect of the order under each supply, of supply under each order, and the interaction (counts and peak beds; England by age, regions for all ages).
- `08_headline_static_benchmark_*`: B5, England, all ages, by period. `static_pct_change` is what the reference's rates per person by region and age predict for the scenario's population; `simulated_pct_change` is the model. `simulated_excess` = `static_excess` + `dynamic_excess`. `dynamic_share` is the dynamic part in % of the simulated excess, blank where the interval of the excess includes 0. For the share use `ratio_of_means`: the per-draw share is unstable when the excess is small (e.g. 2027).
- `09_occupancy_values_*`: England beds occupied on each intervention date (general, ICU, and their sum `all_beds`), total and per 100,000; mean and 95% interval (no interval for `all_beds`).
- `09_occupancy_contrasts_*`: each scenario against its references on those dates. Ratios are ratios of means, without intervals, because daily draws are not kept. `days_earlier_per_100k` (tightening measures only): days before the date at which the scenario reaches the reference's occupancy per 100,000; negative = later; blank = not within 60 days.
- `10_booster_feasibility_*`: boosters in the schedule, by England age band and by region. `rolled_over_doses`: boosters that had to wait because nobody in the age band had had dose 2 and no booster; `rolled_over_at_end`: still waiting on 24 February 2022, so never given. `early_doses`: boosters given sooner after dose 2 than policy allowed (182 days, 91 days from 8 December 2021), assuming people are boosted in the order of their second doses (a lower bound). `delay_*`: the waiting that enforcing the interval within each age band would cause. `interval_*`: days from dose 2 to booster; negative = scheduled before dose 2.
- `07_rt_england_*`: England Rt every 7 days, values and paired differences.
- The full `scenario_summaries.csv` (all ages, periods and regions) stays in `draft/07_contrasts/<ID>/`, because it passes 5 MB with all scenarios.

Columns:
- `scenario_id`, `reference_id`: the comparison is scenario vs reference, draw by draw. IDs are in `scenarios.csv`.
- `is_same_rule`: TRUE marks the headline comparison (same vaccine allocation rule, D-004 item 1). `is_reference`: TRUE marks the registry's `reference_id`. A row can be both; C2 vs C1 and, in 08, A2_scaled_by_age vs B3 are neither.
- `period`: pre_delta (to 31 May 2021), delta (1 Jun-30 Nov 2021), omicron (1 Dec 2021-24 Feb 2022), total.
- `measure`: difference, pct_change, ratio, and the per-100,000 versions.
- `mean`, `median`, `cri_lower`, `cri_upper`: over 2,000 draws; the interval is 95%.
- `pr_above_null`: share of draws in which the scenario is above the reference.
- `ratio_of_means`: use where ratio is blank (some reference draws are zero, e.g. deaths in children).
- `link` in the decomposition: `size` + `age_composition` = `size_and_composition`; adding `vaccine_supply_and_timing` gives `total_vs_observed_2020`. `pct_of_total` is the share of that total.

`mc_check_summary.csv` and `mc_check_daily_edges.csv`: the 2,000 vs 50,000 iteration check; read them with the 2026-12-16 entries in `docs/progress_log.md`.
