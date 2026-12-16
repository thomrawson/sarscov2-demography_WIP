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

---

## D-003 Booster limits from observed booster coverage; B1-referenced contrast required (2026-12-14, approved)

**Decision 1 (boosters).** Set sircovid's existing `booster_proportion` argument to observed
booster (third-dose) coverage on 2022-02-24 divided by the D-002 dose-1 ceiling, by region x 17
age bands, capped at 1, with capped bands logged. Apply the same proportions unchanged to the 2047
and other populations. Do not copy sircovid internals. All queue uptake limits (first doses and
boosters) now come from observed coverage; dose 2 still follows dose 1.

**Why.** South West test (handoff/D002_booster_test_*.csv, seeded, 20 draws):
- With boosters tied to the dose-1 limits (D-002 as committed), booster coverage was 0-17% in
  under-30s against 21-52% observed, and 94-100% in 40-69 against 76-94%. Separate limits
  reproduce observed booster coverage in every band except 75-79 (capped at 100% against 104%
  observed).
- Outcomes do not differ measurably: separate minus tied is -71 admissions [-1,067, 1,104], -16
  hospital deaths [-106, 77], about 0.3%.
- 10.4k boosters (0.3% of supply) go unused, all in the last six days (19-24 Feb 2022). This is
  exactly the capped 75-79 excess and needs no fix.
- One rule for the methods: all uptake limits are set to observed coverage by region and age.

**Decision 2 (contrast).** `07_contrasts` must report the ageing contrast against B1 (2047 queue
vs the 2020 population under the same queue) alongside the contrast against A1 (2047 queue vs
observed 2020 rollout). The B1-referenced contrast cancels any error left by the allocation rule.
Report it as a robustness check for the central scenario and for every Module C scenario.

**Why.** B1 - A1 stays at -6 to -7% whether boosters are tied or separate (seeded South West:
admissions -6.8% / -7.1%, hospital deaths -6.0% / -6.3%, all deaths -5.5% / -5.8%). So the booster
mix is not the cause. The remaining error is most likely the queue's complete-the-course rule and
its faster, strictly oldest-first delivery. That error is roughly one eighth the size of the
ageing effect (A2-central - A1: +57% admissions, dev config) and runs the opposite way, so the
A1-referenced estimate is conservative.

**Corrects the D-002 response-letter draft.** Replace its last sentence with:
"Cumulative admissions and deaths under B1 are [6-7]% lower than in the historic baseline, about
one eighth the size of the ageing effect and in the opposite direction, so the main estimates are
conservative with respect to the allocation rule. Comparing the 2047 population with the 2020
population under the same allocation rule (B1), which removes this error, gives an ageing effect
of [Z]% (Supplementary Table [n])."
Add to the methods/SI text: booster uptake limits are set to observed booster coverage by region
and age, and a small number of boosters (0.3% in the South West) remain undelivered in the final
week because the capped 75-79 band cannot absorb them.

**Outputs.** Add per-draw booster coverage to `per_draw_coverage.csv` if cheap, so delivered
boosters can be checked from model output and not only from the schedule.

---

## D-004 Same-rule references, 35 runs, B1-referenced headline, Monte Carlo check, England Rt (2026-12-14, approved)

Records Thom's decisions logged by Claude Code on 2026-12-14 ("Decisions from Thom on changes
4-7") and adds the reference mapping and headline choice.

**1. Headline estimand: the same-rule comparison leads.** The ageing ratio ("2047 vs 2020 under
identical assumptions") is defined against the 2020 population under the same allocation rule:
B1 for the central JCVI-queue scenario. The comparison against A1 (observed 2020 rollout) is
reported alongside it as the effect relative to the pandemic that happened. The two differ by
B1 - A1, the allocation rule's own error, so total vs reality = demographic effect + rule error.
Abstract, Results and the summary forest plot use the same-rule comparison. This **supersedes
D-003 decision 2**, which treated the B1 comparison as a robustness check.
(Dev configuration, South West: A2_central is +57% admissions vs A1 and about +68% vs B1.)

**2. Same-rule reference for every scenario.** `scenarios.csv` gets a column
`same_rule_reference_id`. `07_contrasts` computes contrasts against both `reference_id` and
`same_rule_reference_id` and labels each row with the reference it used:
- B1: A2_central, A3_2027, A3_2037, A4_low_central, A4_high_central, C1, G1, G2
- C4: C2, C3 (younger adults first; C4 is the 2020 counterpart, since scaled supply equals
  observed supply in 2020)
- D1_2020_jcvi, E2_2020_jcvi, E3_2020_jcvi, E4_2020_jcvi: D1_2047, E2_2047, E3_2047, E4_2047
- Same as `reference_id` (already the same rule): A2_observed, A2_scaled_by_age, A4_*_observed,
  A4_*_scaled_by_age, B3, B4_2047
- E1: none (reference A2_central only; E1 changes the 80+ mix within 2047)

**3. Four extra 2020 queue runs; total 35.** D1_2020_jcvi, E2_2020_jcvi, E3_2020_jcvi,
E4_2020_jcvi: rtm_baseline 2019, vaccine_supply = observed, vaccine_allocation = jcvi, with each
sensitivity's contact or severity setting. The existing observed-schedule 2020 runs stay. Each
sensitivity's ageing ratio (2047 vs its _jcvi run) is compared with the central same-rule ratio
(A2_central vs B1). If BMRC time becomes tight, the four observed-schedule 2020 runs for D1 and
E2-E4 are the first to drop.

**4. Decomposition.** Report B1 - A1 next to the "vaccine supply and timing" link
(A2_central - A2_scaled_by_age), because that link compares the queue with the observed
allocation and so contains the rule's error.

**5. Monte Carlo check (change 4).** Use A1 and A2_scaled_by_age, not A2_central, because the
queue changes (D-001 part 1, D-002, D-003) changed A2_central's code. The comparison is with the
50,000-iteration runs (06 20260714-124825-062b6f77 and 20260416-111519-86c526ae). Only daily means
and daily intervals survive from those runs, so compare cumulative means, peak means and daily
interval edges (cumulative intervals cannot be checked). Accept if means differ by under 1% and
interval edges by under 2%. 2 scenarios x 7 regions x 2,000 iterations on BMRC, submitted by Thom
after change 5 is committed, with a step-by-step BMRC guide from Claude Code.

**6. England Rt difference trajectory.** Paired, with interval: England Rt per draw is the
population-weighted mean of regional Rt within each draw (as 04 already does for England Rt),
built in 04 and kept every 7 days.

**Response letter (updates the D-002/D-003 drafts).** Lead with the same-rule ageing effect
[Z]% (2047 vs 2020 under the same allocation rule). Then give the effect relative to the observed
2020 pandemic [W]%, and explain that the difference ([6-7]%) is the allocation rule's own error,
measured by B1 against the historic baseline. This answers R1.2, R3.1 and R3.4 together.

---

## D-004 amendment: E1 references (2026-12-14, approved)

**Corrects D-004 item 2**, which said E1 has no same-rule reference.
- `reference_id` = A2_central: the effect of the within-80+ reweighting itself (the correction
  R1.9 asks about).
- `same_rule_reference_id` = B1: the headline ageing effect including ageing within the 80+ group.

**Build rule.** Define E1's 80+ severity multiplier as the severity implied by the 2047 internal
80+ mix (80-84, 85-89, 90+) divided by the severity implied by the 2020 internal mix, so that it
equals 1 for the 2020 population. The fitted multipliers already reflect the 2020 mix, so B1 is
then a valid 2020 counterpart and needs no separate E1_2020 run. Run count unchanged (35).

---

## D-004 amendment 2: Monte Carlo check comparison run (2026-12-16, approved)

**Corrects D-004 item 5.** The submitted 50,000-iteration scaled-by-age run (principal 2047) is
06 `20260629-180839-9900efd8`, not `20260416-111519-86c526ae` (an April run). 9900efd8 is the
run listed for the "scaled by age" vaccine scenario in submission_orderly_ids.txt (Fig 4 grid and
SI). `analysis/mc_check.R` already uses it, so no code change is needed. The A1 comparison run is
06 `20260630-043809-1a10d56c` (identical outputs to the 14 July re-parse 20260714-124825-062b6f77).

---

## D-005 Infection seeding scales with the scenario's own population (2026-12-16, approved)

**Decision.** The seeding rate for each variant is computed from the population of the scenario
being run, not from the 2020 population. The SI already defines it this way: the wildtype is
seeded at 10 per million of total regional population per day (phi = (1/100,000) * sum_i N^i) and
each variant at 2 per million per day over seven days. In a 2047 run, N^i is the 2047 regional
population. Seeding dates, age group (15-19) and vaccine class are unchanged.

**Why.** The current code uses the 2020 population in every scenario, so a 13.9% larger 2047
population starts from a 12% lower initial prevalence. Three consequences:
1. The model is frequency-dependent: the SI derives the contact matrix as a person-to-person rate
   by dividing by population, and the next-generation matrix carries N as a separate factor, so
   per-capita dynamics are invariant to population size. A size-only scenario must therefore
   reproduce the 2020 per-capita result exactly. B3 did not.
2. Claude Code's B3 test (200 draws, handoff/B3_infection_seeding_test_200_draws.csv) measured the
   artefact and showed scaling removes it:
   - South West admissions: -3.6% (-4.6, -2.5) as now, vs -0.6% (-1.6, 0.4) scaled
   - South West all deaths: -7.5% (-9.4, -5.6) as now, vs -1.3% (-3.2, 0.6) scaled
   - Midlands admissions: -2.1% (-2.7, -1.6) vs +0.2% (-0.4, 0.8)
   - Midlands all deaths: -4.0% (-4.7, -3.2) vs +0.5% (-0.4, 1.3)
   The mechanism is a delay: lower starting prevalence reaches any given level later, and the
   lockdown dates are fixed, so each wave is caught at a smaller size. The effect compounds over
   four seedings and is largest in the first wave, where severity was highest.
3. The artefact lands inside the "population size" term of the decomposition that Referee 3's
   major comment 1 asks for, and it runs against the paper: the submitted and current results
   understate the ageing effect on deaths by several percent.

**Rejected: keeping the unscaled production runs as a sensitivity.** No referee raised importation
scaling, the unscaled version contradicts the SI's own equation (so it is a correction, not an
alternative assumption), and presenting it as a scenario would invite the question of why it was
considered. The magnitude is already documented by the B3 test above if it is ever asked.

**Consequences.**
- Unaffected (2020 population): A1, B1, B4_2020, C4. Of the 17 scenarios in flight, B1, B4_2020
  and C4 can be kept.
- To run again: the 14 in-flight scenarios on projected populations, plus A2_scaled_by_age (whose
  2,000-iteration run is already complete but now invalid), plus B3. 16 scenarios, 112 simulation
  tasks.
- Invalid outputs must not be left where they can be mistaken for valid ones later: remove or
  clearly mark the superseded 06 runs, and record the superseded IDs in the progress log.
- The not-yet-ready scenarios (D1, E1-E4, G1, G2) are unaffected, as they have not been run.
- Response letter and SI: this changes results relative to the submission. State plainly that
  seeding is proportional to the population of the scenario being simulated, as the SI specifies,
  and that correcting it increases the estimated effect of ageing on deaths.

**B3 itself.** The B3 code is correct either way; commit it with its log entry and test table
independently of this decision.
