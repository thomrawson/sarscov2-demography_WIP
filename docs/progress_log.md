# Progress log (COVID 2047 revision)

Written by Claude Code and read by the planning chat on claude.ai. Append one entry per commit or
finished task, newest at the bottom. Never edit earlier entries; correct them with a new entry.
Keep entries short and factual, and put key numbers in, so the planning chat needs nothing pasted.

Template:

```
## YYYY-MM-DD: <short title>
- Commits: <hash> <one-line message> (one line per commit)
- Implements: <decision ID and/or plan item, e.g. D-001, codebase change 3, scenario B1>
- Changed: <files/functions, one line each>
- Tests (dev config: south_west, 20 iterations, stochastic): <what was compared, result, key numbers>
- Outputs: <files copied to handoff/, with source orderly IDs>
- Deviations from plan/decision: <none, or what and why>
- Open questions for Thom: <none, or list>
- Next: <next item>
```

---

## 2026-12-14: Phase 1 changes 1, 2, 8, 9 (transcribed by the planning chat from Claude Code's report)
- Commits (branch `revision`, not pushed):
  - 402f4c0 Docs: updated CLAUDE.md and revision_plan.md
  - 4b535f3 Vaccine supply x allocation, build_schedule(), Q2; old rules retired
  - a0a92ff Contact hook, contact_assumptions (D2 removed)
  - 2cf27ac Severity hook, severity_assumptions
  - 082d67c scenarios.csv (31 runs, 19 ready) and registry-driven SLURM wrappers
  - 5ca142a Per-draw final coverage by age and dose (per_draw_coverage.csv)
- Implements: codebase changes 1, 2, 8, 9; B1 first look.
- Tests: old-code vaccine schedules and whole baselines identical for all 7 regions; central
  simulation identical. Contact and severity hooks give output identical to unhooked runs, and their
  defaults match the old code. Wrappers dry-run correctly (19 tasks each for 02/04/05, 133 for 03). Labelled
  run identical to old code. Coverage output checked against the schedules for central, C1 and B1.
- B1 (South West, thousands of doses): observed 4,659 / 4,391 / 3,610 (dose 1 / dose 2 /
  booster); queue 4,214 / 4,214 / 3,610; shortfall 445 / 177 / 0. Causes: uptake ceilings below
  observed coverage, and the 2020 target allocating to empty care-home groups (80+ queue
  coverage 87%). Both are addressed by D-001.
- Note: model coverage sits 0.4-0.9 points above the schedule (sircovid over-delivery, all scenarios).
- Not done: run.R and the Fig1/Fig4/Fig5 configs still use vaccine_assumptions.
- Next: D-001 (two commits), then run.R/Fig configs, then explicit seeds (change 3) before
  any production submission. Do not submit the wrappers until seeds are in.

## 2026-12-14: D-001 part 1, 2020 queue target without care-home groups
- Commits: (this entry's commit) D-001 part 1: build the 2020 queue target as c(population, 0, 0); dfd44c8 Docs: decisions log, progress log, submission orderly IDs (docs only)
- Implements: D-001 part 1 (scenario B1, C4).
- Changed: src/02_parameters/R/schedule.R, build_schedule(): the queue target is round(vaccine_priority_proportion(uptake) * c(population, 0, 0)) for every population; rtm_baseline uses sircovid_population(region). vaccine_priority_population(region) is no longer used.
- Tests (dev config: south_west, 20 iterations, stochastic):
  - Unaffected scenarios, whole parameters_base.rds for all 7 regions identical(): A1 (2020 observed schedule) and A2_central vs old code; C2 (2047 S1 x Q2) vs before this change. Only 2020 x queue scenarios (B1, C4) change.
  - B1 (thousands of doses, observed / queue before / queue after part 1): dose 1 4,658.5 / 4,213.7 / 4,214.9; dose 2 4,391.0 / 4,213.7 / 4,214.9; booster 3,609.6 / 3,609.6 / 3,609.6. Care-home groups now get 0 doses (were 73k per dose type), so about 74k more of each dose reach modelled people; 80+ queue coverage 87% -> 95%. Remaining gap -443.6k dose 1, -176.1k dose 2: every band sits at the fixed 80/90/95% ceilings, below observed coverage of 86-100% (dose 1). That gap is D-001 part 2.
  - C4 (2020, S1 x Q2) builds and simulates; totals as B1; 0 care-home doses; 18-49 reach half their first doses on days 74-106 vs 105-198 under B1, 50-69 on days 161-204 vs 68-99. Model dose-1 coverage 81% (15-39), 91% (40-49), 95-96% (50+).
- Outputs: handoff/B1_queue_vs_observed_south_west_D001_part1.csv (by dose x 19 groups: observed, queue before, queue after part 1, coverage, mean model coverage over 20 draws). Sources: 02 20261214-155133-85511192 (observed), 20261214-140220-2a42c0c9 (queue before), 20261214-155046-041f7a5d (queue after); 03 B1 20261214-155245-b91473b5, C4 20261214-155334-dd14db3c.
  - handoff/D001_part2_options_south_west_prototype.csv and _prototype_script.R: scratch prototype of part 2 (not in the pipeline), see open questions.
- Deviations from plan/decision: D-001 part 2 not implemented; stopped as instructed (see below).
- Open questions for Thom (D-001 part 2):
  1. Dose-2 ceilings cannot be set inside sircovid's queue. vaccine_schedule_future() uses one target per priority group for doses 1 and 2 (population_left = rep(priority_population, n_doses)); everyone given dose 1 is queued for dose 2 after 77 days. Separate dose-2 ceilings need a local copy of vaccine_schedule_future() that calls the internal sircovid:::vaccination_schedule_exec() with its own dose-2 target.
  2. Prototype (south_west, B1 supply, thousands, dose 1 / dose 2 / booster): observed 4,658.5 / 4,391.0 / 3,609.6; (a) dose-1 ceilings only = observed dose-1 coverage, dose 2 follows: 4,525.1 / 4,524.4 / 3,609.6; (b) separate dose-1 and dose-2 ceilings: 4,525.1 / 4,387.4 / 3,609.6. Only 75-79 needed capping (observed coverage > 1, both doses).
  3. Neither option closes the dose-1 gap: about 133k first doses (15-29: 76-78% vs observed 86-91%) are still missing, and in (b) 137k doses of supply go unused in the final ~6 weeks (from about day 400 of 444). The queue gets to 15-29 last, and in the final weeks it leaves supply unused while their targets are still unmet. Totals would not be "close to zero" as D-001 expects. Under (a), dose 2 overshoots the observed total by 133k because everyone given dose 1 gets dose 2.
- Next: D-001 part 2 after a decision on the above; run.R and Fig1/Fig4/Fig5 configs (separate commit, done next); then explicit seeds (change 3).

## 2026-12-14: run.R and Fig1/Fig4/Fig5 configs moved to the new scenario arguments
- Commits: (this entry's commit) Update run.R and Fig1/Fig4/Fig5 configs to the new scenario arguments
- Implements: D-001 "Also in phase 1" (run.R and figure configs).
- Changed:
  - src/Fig1_Population_Change, Fig4_Health_Outcomes, Fig5_Transmission_Differences orderly.yml: vaccine_assumptions replaced by vaccine_supply, vaccine_allocation, contact_assumptions, severity_assumptions (defaults observed, observed, polymod, covid_fit, i.e. the old default "baseline"); every query uses all four. Historic-baseline dependencies (old "baseline") now match observed x observed with the same contact and severity settings as the scenario, so each sensitivity is drawn against its own 2020 pair.
  - run.R: grids come from scenarios.csv (ready rows), as in the BMRC wrappers; figure calls pass vaccine_supply = "scaled_total", vaccine_allocation = "jcvi" (the central scenario) where they passed "baseline_scaled_up_and_reallocated".
  - Fig2, Fig3, Fig6 and the Fig scripts did not use vaccine_assumptions; unchanged.
- Tests: YAML parses; no query references an undeclared parameter; no vaccine_assumptions left in the three configs. run.R evaluated with orderly_run mocked: 19 calls each to 02/04/05/06, 133 to 03 (19 ready scenarios x 7 regions), 1 per figure task; every call passes only parameters the task declares. The figure tasks were not run (they need full 04-06 runs).
- Outputs: none.
- Deviations from plan/decision: none. Note: the figure tasks can no longer find the submission's archived runs (those runs lack the new parameters). To re-render a submitted figure, use the pre-revision code (commit 8393f88) with the IDs in submission_orderly_ids.txt.
- Open questions for Thom: none beyond D-001 part 2 (previous entry).
- Next: D-001 part 2 once decided; explicit seeds (change 3) before any BMRC submission.
