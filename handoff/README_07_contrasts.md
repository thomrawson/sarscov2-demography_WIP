# Files from 07_contrasts, 08_static_benchmark, 09_occupancy_at_interventions and 10_booster_feasibility

File names end with the orderly ID of the task. Use the newest ID.

| ID | Scenarios | Status |
|---|---|---|
| 20261222-121449-d8ce88fe (07); 08 20261222-121449-b4453614; 09 20261222-121447-cd31e717; 10 20261222-121544-61850bb6 | All 43 scenarios (10: 37): E2 with immunity from 50+, E3 on the deflated curve, and E3U (the earlier, undeflated E3 runs) | CURRENT. Every row not involving E2 or E3 is identical to 20261220. The decomposition, Shapley and Module C files are byte-identical and were not copied again: use the 20261220 ones |
| 20261220-163433-24869a0f (07); 08 20261220-164313-d873df10; 09 20261220-170133-0e0c1e3f; 10 20261220-170237-29a05526 | All 40 scenarios (10: 37): adds E2-E4 and the Shapley corners B6-B8 | Replaced by 20261222: **its E2 rows (55+ boundary) are superseded, and its E3 rows are now E3U.** Its decomposition, Shapley and Module C files are still current. Rows for the 28 earlier scenarios are identical to 20261218-090004 |
| **The 20261217 and earlier 07, 08 and 09 files below** | | Superseded: they predate the D-006 re-runs, which are in every file from 20261218-013327 on |
| 20261217-144222-2310f075 (07) | All 20 ready scenarios (2,000 iterations, 7 regions, D-005 seeding); adds C2 vs C1 and the Module C factorial | Replaced by 20261220 |
| 20261217-144600-f28e2f6a (08) | Static benchmark (B5), same 20 scenarios | Replaced by 20261220 |
| 20261217-150535-6913fd9d (09) | Hospital occupancy at intervention dates, same 20 scenarios | Replaced by 20261220 |
| 20261217-163531-f6036b71 (10) | Booster feasibility under the D-006 rules, the 18 vaccinated scenarios | Replaced by 20261220 |
| 20261217-160857-9cc2b8f2 (10) | Same schedules as 163531, without the split by cause | Replaced by 163531 |
| 20261217-152954-3dcf4eea (10) | Schedules before D-006 | Superseded by D-006; kept as the "before" table |
| 20261217-135702-ce4674e0 (07) | As 144222, without C2 vs C1 and the factorial | Still valid; replaced by 144222. Its decomposition and coverage files are identical to the new ones and were not copied again |
| 20261216-183927-21862f7f | A1, A2_scaled_by_age (2,000 iterations, 7 regions) | **SUPERSEDED by D-005 (do not use the A2_scaled_by_age or contrast rows).** A2_scaled_by_age was run before infection seeding was scaled with population. A1 values remain valid |

Files:
- `07_headline_contrasts_*`: England, all ages, whole period. Start here.
- `07_decomposition_*`: links of the A2_central - A1 chain, by region, period and age (England) or all ages (regions).
- `07_shapley_england_*`: Shapley values (D-011), England only. `order = shapley` is the value; the other orders give each factor's contribution in that order. They sum to A2_central - A1.
- `07_shapley_shares_*`: each factor's % of A2_central - A1, as a ratio of means.
- `07_coverage_summary_*`: final vaccine coverage by region, age and dose (dose 3 = booster).
- `07_module_c_factorial_*`: supply x allocation in the 2047 population: effect of the order under each supply, of supply under each order, and the interaction (counts and peak beds; England by age, regions for all ages).
- `08_headline_static_benchmark_*`: B5, England, all ages, by period. `static_pct_change` is what the reference's rates per person by region and age predict for the scenario's population; `simulated_pct_change` is the model. `simulated_excess` = `static_excess` + `dynamic_excess`. `dynamic_share` is the dynamic part in % of the simulated excess, blank where the interval of the excess includes 0. For the share use `ratio_of_means`: the per-draw share is unstable when the excess is small (e.g. 2027).
- `09_occupancy_values_*`: England beds occupied on each intervention date (general, ICU, and their sum `all_beds`), total and per 100,000; mean and 95% interval (no interval for `all_beds`).
- `09_occupancy_contrasts_*`: each scenario against its references on those dates. Ratios are ratios of means, without intervals, because daily draws are not kept. `days_earlier_per_100k` (tightening measures only): days before the date at which the scenario reaches the reference's occupancy per 100,000; negative = later; blank = not within 60 days.
- `10_booster_feasibility_*`: boosters in the schedule, by England age band and by region. `rolled_over_doses`: boosters that had to wait because nobody in the age band had had dose 2 and no booster; `rolled_over_at_end`: still waiting on 24 February 2022, so never given. `early_doses`: boosters given sooner after dose 2 than policy allowed (182 days, 91 days from 29 November 2021; 8 December in 152954), assuming people are boosted in the order of their second doses (a lower bound). `delay_*`: the waiting that enforcing the interval within each age band would cause. `interval_*`: days from dose 2 to booster; negative = scheduled before dose 2. Boosters never given (all ages only): `undelivered_stuck` = scheduled for an age band with nobody eligible left; `undelivered_no_demand` = supply beyond willing, eligible demand, split into `no_demand_due_to_interval` (would have been given without the minimum interval) and `no_demand_without_interval` (unused in any case). Differences of a few tens are rounding.
- `D006_schedule_regression.csv`: boosters moved by D-006, by scenario. `D006_south_west_100_draws.csv`: effect on outcomes, South West, 100 paired draws; `_old` and `_new` are before and after D-006.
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
