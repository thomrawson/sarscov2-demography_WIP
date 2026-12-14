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

---

## D-002 Vaccine queue uptake: dose-1 ceilings only, sircovid scheduler unchanged (2026-12-14, approved)

**Supersedes D-001 part 2** (the separate dose-2 ceilings). D-001 part 1 (no care-home groups in
the 2020 target) stands and is implemented.

**Decision.** Set dose-1 uptake ceilings by region x 17 age bands to observed first-dose coverage
on 2022-02-24 (`data_vaccination.csv` / 2020 population), capped at 1, and log capped bands.
Keep sircovid's `vaccine_schedule_future()` as it is, so dose 2 follows dose 1 after 77 days. Do
not add separate dose-2 ceilings or copy `sircovid:::vaccination_schedule_exec()`. Apply the same
proportions unchanged to the 2047 and other populations. This replaces the old fixed ceilings
(0% for 0-14, 80% for 15-39, 90% for 40-49, 95% for 50+).

**Why.** Claude Code's South West prototype (handoff/D001_part2_options_south_west_prototype.csv):
- Option (a), this decision, uses exactly the observed supply (doses 1 + 2 = 9,049.5k, the same
  as observed). First-dose coverage matches observed in every band from 30-34 to 80+. The
  remaining difference moves 133k doses from first to second doses, because sircovid assumes every
  first-dose recipient completes the course (in reality about 268k did not). This puts 15-29 at
  76-78% first-dose coverage vs 86-91% observed, and 10-14 at 35% vs 41%.
- Option (b), separate dose-2 ceilings, needs a local copy of sircovid internals and leaves 137k
  doses unused in the final six weeks, which would be a new artefact.
- Matching who came forward when exactly would need a model of vaccine-seeking behaviour, which
  is out of scope.

**Test (dev configuration; copy tables to handoff/).**
1. B1 vs observed by dose and age band, including booster totals and booster coverage by age.
   Confirm whether the booster queue uses the same ceilings and report what changed.
2. B1 minus A1 cumulative admissions, hospital deaths and all deaths (mean and 95% interval over
   20 draws), alongside A2-central minus A1 for scale. This is the error the allocation rule
   itself introduces, and the key number for the response letter.
3. A1 and other observed-schedule scenarios unchanged.

**Consequences.**
- Every queue-based scenario changes (central, B1, B3, C1-C4, and sensitivities built on the
  central rule). The effect is largest where supply is not binding (central scaled supply, C3).
  Expect the central 2047 excess (674k admissions, 165k hospital deaths) to fall. A1 and
  observed-schedule runs are unchanged. The run count stays at 31.
- SI: replace the uptake table with region x age dose-1 ceilings (or a summary plus a CSV), state
  the complete-the-course assumption, and report B1 vs observed coverage.
- Response letter (R1.2, R3.4), draft to finish with the B1 - A1 numbers:
  "To address R1.2 and R3.4, we validated the allocation algorithm by giving it the observed
  2021-22 daily dose supply in the 2020 population (scenario B1). This showed that our original
  uptake assumptions (80-95%) sat below observed coverage, so first-dose uptake is now set to the
  coverage observed by 24 February 2022 in each region and five-year age band. With these inputs
  the algorithm uses every observed dose and reproduces first-dose coverage in all age bands from
  30 upward. The remaining difference is in 10-29-year-olds: like the model's own scheduler, the
  algorithm assumes every first-dose recipient completes the primary course, so about [3]% of
  primary doses move from first to second doses relative to reality. Exactly matching who came
  forward when would require modelling vaccine-seeking behaviour, which we do not attempt.
  Cumulative admissions and deaths under B1 differ from the historic baseline by [X]% and [Y]%,
  against an ageing effect of [Z]%."
