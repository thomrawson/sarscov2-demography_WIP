# Files from 07_contrasts

File names end with the 07_contrasts orderly ID. Use the newest ID.

| ID | Scenarios | Status |
|---|---|---|
| 20261217-135702-ce4674e0 | All 20 ready scenarios (2,000 iterations, 7 regions, D-005 seeding) | **Current** |
| 20261216-183927-21862f7f | A1, A2_scaled_by_age (2,000 iterations, 7 regions) | **SUPERSEDED by D-005 (do not use the A2_scaled_by_age or contrast rows).** A2_scaled_by_age was run before infection seeding was scaled with population. A1 values remain valid |

Files:
- `07_headline_contrasts_*`: England, all ages, whole period. Start here.
- `07_decomposition_*`: links of the A2_central - A1 chain, by region, period and age (England) or all ages (regions).
- `07_coverage_summary_*`: final vaccine coverage by region, age and dose (dose 3 = booster).
- `07_rt_england_*`: England Rt every 7 days, values and paired differences.
- The full `scenario_summaries.csv` (all ages, periods and regions) stays in `draft/07_contrasts/<ID>/`, because it passes 5 MB with all scenarios.

Columns:
- `scenario_id`, `reference_id`: the comparison is scenario vs reference, draw by draw. IDs are in `scenarios.csv`.
- `is_same_rule`: TRUE marks the headline comparison (same vaccine allocation rule, D-004 item 1). `is_reference`: TRUE marks the registry's `reference_id`. A row can be both.
- `period`: pre_delta (to 31 May 2021), delta (1 Jun-30 Nov 2021), omicron (1 Dec 2021-24 Feb 2022), total.
- `measure`: difference, pct_change, ratio, and the per-100,000 versions.
- `mean`, `median`, `cri_lower`, `cri_upper`: over 2,000 draws; the interval is 95%.
- `pr_above_null`: share of draws in which the scenario is above the reference.
- `ratio_of_means`: use where ratio is blank (some reference draws are zero, e.g. deaths in children).
- `link` in the decomposition: `size` + `age_composition` = `size_and_composition`; adding `vaccine_supply_and_timing` gives `total_vs_observed_2020`. `pct_of_total` is the share of that total.

`mc_check_summary.csv` and `mc_check_daily_edges.csv`: the 2,000 vs 50,000 iteration check; read them with the 2026-12-16 entries in `docs/progress_log.md`.
