# Decisions log (COVID 2047 revision)

Written from the planning chat on claude.ai and approved by Thom before it is added here.
Claude Code: read-only. Where a decision here conflicts with `docs/revision_plan.md`, the
decision wins. Decisions are numbered in order and never renumbered. A later decision can replace
an earlier one ("Supersedes D-00x"); the earlier entry stays for the record.

Format: ID, date, status, decision, why, what to implement, how to test, manuscript or response
consequences.

---

## D-001 Calibrate the JCVI vaccine queue to observed uptake (2026-12-14, approved)

**Decision.** Change the JCVI priority queue (`build_schedule()`, allocation Q1) so that, with
observed 2020 supply, it delivers the observed number of doses by dose type, age band and region.
Only the timing and allocation order differ from the historic rollout. Two fixes, as two commits:

1. **Care-home target (bug).** Build the 2020 queue target the same way as the 2047 one,
   `c(population, 0, 0)`, not from `vaccine_priority_population(region)`. The model has no
   care-home population (`carehome_beds = 0`), so the current 2020 target sends about 73,000 doses
   of each kind (South West) to empty care-home groups. It also removes care-home residents
   from the 80+ target, which caps 80+ queue coverage at 87%.
2. **Uptake ceilings.** Replace the fixed ceilings (80% for 15-39, 90% for 40-49, 95% for 50+, 0
   for 0-14) with ceilings for dose 1 and dose 2 by region x 17 model age bands, set to observed
   cumulative coverage on 2022-02-24 from `data_vaccination.csv`, divided by the 2020 population.
   Cap them at 1 and log every capped region x band. Apply the same proportions to the 2047 and
   other populations. Boosters are unchanged: the booster totals already match the observed totals.

**Why.** On the dev configuration, B1 (South West) under-delivered 445k first doses (9.6%) and
177k second doses (4.0%) against the observed schedule, and every age band was 3-16 points short.
The headline compares 2047-under-queue with 2020-under-observed rollout, so a queue that
under-vaccinates inflates the apparent ageing effect. Using observed uptake as an input keeps the
paper's premise: same behaviour and policy, different population.

**Test (dev configuration).**
- B1: total doses by type, observed vs queue, and final coverage by age band. Report the remaining
  difference by band (expected: close to zero in totals, with timing differences remaining).
- C4 (2020 population x Q2) runs and its schedule is sensible.
- Unaffected scenarios (historic schedule, baselines, hooks at default) are unchanged.
- Copy the B1 comparison table to `handoff/` and summarise it in `docs/progress_log.md`.

**Consequences.**
- The central S&R results (674,004 admissions and 164,977 hospital deaths in the submission) will
  change. Expect them to fall. The production reruns at 2,000 iterations pick this up at no
  extra cost.
- SI: replace the uptake table ("Assumed vaccine uptake by age groups") and the care-home text in
  the roll-out section. Add one sentence on sircovid's small over-delivery of doses (0.4-0.9
  coverage points, all scenarios).
- Response letter: say plainly that the allocation rule was recalibrated after the validation
  requested by reviewers (B1), and report B1's remaining difference.

**Also in phase 1 (separate commit, after D-001).** Update `run.R` and the Fig1, Fig4 and Fig5
task configs from `vaccine_assumptions` to the new scenario arguments. At the moment they only
find old archived runs.

**Not decided.** A lower-uptake-in-2047 sensitivity is out of scope for the lean plan unless Thom
adds it later.
