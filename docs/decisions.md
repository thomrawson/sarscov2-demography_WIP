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

---

## D-006 Booster eligibility checked when the schedule is planned, with a minimum dose interval (2026-12-17, approved)

**The problem.** The rule "no booster without a second dose" is enforced when the model delivers
doses, but not when the schedule is planned. sircovid's scheduler fills each age group up to its
booster uptake target without checking how many people in that group have completed the primary
course. At simulation time the model boosts only people in V3/V4, so the surplus waits for that
same age group and is never offered to anyone else. Nobody is wrongly boosted; doses get stuck
with a group that cannot use them.

With the JCVI order this never arises, because older groups complete the primary course long
before boosters begin. It bites hard under the younger-adults-first order.

**Evidence** (handoff/10_booster_feasibility_20261217-152954-3dcf4eea.csv, England, task 10):

| Scenario | Boosters never given | Worst age bands | Boosters under 91 days after dose 2 | 5th pct interval |
|---|---|---|---|---|
| C2 | 7.2% (1.82M) | 65-69: 63%, 60-64: 25% | 9.0% | -21 days |
| C3 | 2.7% (0.71M) | - | 17.7% | +13 days |
| C4 | 5.9% (1.33M) | 50-54: 59% | 19.9% | -7 days |
| JCVI order (A2_central, A3_*, A4_*_central, B1, C1) | 0.00% | - | <=1.2% | 113-139 days |
| Observed order (A1, A2_observed, B3, *_scaled_by_age) | 0.12-0.15% | - | <=0.2% | 155-161 days |

Worked example (C2, South West, 65-69): 261,000 boosters planned, 117,000 people with a second
dose, about 144,000 doses that can never be given.

Two points make this decisive. First, the waste is concentrated in the ages that drive hospital
burden, so the finding that younger-first produces more admissions and deaths is partly an
artefact. Second, C2 and C4 waste doses in *different* age bands (65-69 vs 50-54), so the
artefact does not cancel in the C2 - C4 same-rule contrast that D-004 makes the headline; it
mixes two distortions.

A negative 5th-percentile interval means the schedule asks for boosters in people who have not yet
had a second dose at all.

**Principle.** If younger adults are vaccinated first, 65-69-year-olds genuinely are not eligible
when boosters begin. That is a real consequence of the policy and must stay. What is not real is
that their doses then evaporate: no programme discards vaccine because the intended recipient is
ineligible, it offers it to the next eligible person. The fix keeps the consequence and removes
the accounting artefact.

**Decision 1: move the eligibility check into planning.** In `build_schedule()`, a group may be
allocated boosters on a given day only up to the number of its people who have completed the
primary course at least the minimum interval earlier (per decision 3) and have not yet been
boosted, derived from the schedule's own dose-1 and dose-2 timing. Any surplus that day passes to
the next group in the queue that has eligible people.

**Decision 2: uptake ceilings still apply to groups receiving passed-on doses.** No group exceeds
its observed booster uptake (D-003). Exceeding it would assume people who declined in reality
accept in the counterfactual, which is an invented behavioural change, not a demographic effect,
and the paper's premise is the same behaviour and policy in a different population. Boosters may
therefore still go undelivered, but for a different and interpretable reason: supply exceeded
willing, eligible demand. Task 10 must report that residual separately from doses stuck with an
ineligible group, so the two can be distinguished in the SI.

**Decision 3: enforce a minimum dose-2-to-booster interval in planning.** 182 days (six months)
up to and including 28 November 2021, and 91 days (three months) from 29 November 2021. Source:
gov.uk, "All adults to be offered COVID-19 boosters by end of January" (JCVI advice published
Monday 29 November 2021; the dosing gap reduced from six months to three after the second dose),
https://www.gov.uk/government/news/all-adults-to-be-offered-covid-19-boosters-by-end-of-january.
This replaces the unsourced "8 December 2021" used in Claude Code's first check.

Without this, fixing the waste alone would swap one bias for another: the waste penalises
younger-first, while boosting 9-20% of people within 91 days of their second dose flatters it.
A single eligibility constraint handles both.

**Compatible with D-003.** That rule was about not duplicating logic sircovid already performs
correctly. Here the scheduler cannot express the constraint at all, and the fix lives in
`build_schedule()`, which we own and rewrote in codebase change 2, using the schedule's own dose-2
timing. No sircovid internals are copied.

**Corrects D-005.** C4 was listed there as unaffected (2020 population) and keepable. It is
affected by this decision and must be re-run.

**Tests.**
1. Every scenario that does not use the younger-first order produces a byte-identical schedule to
   the current code, C1 included. Regression, not assumption.
2. Re-run task 10: stuck doses fall to about zero in C2-C4, and any residual is reported as
   supply exceeding willing eligible demand.
3. Realised dose-2-to-booster intervals in C2-C4 respect the policy minimum; no negative values.
4. South West prototype before committing BMRC jobs.

**Scope.** C2, C3 and C4 re-run: 3 scenarios x 7 regions = 21 simulation jobs, then 07, 08, 09 and
10 again. The submitted paper is unaffected (observed and JCVI orders waste 0-0.15%), so nothing
needs disclosing about the submission on this point.

**Write-up.** The SI must state the booster eligibility rule (primary course complete, minimum
interval elapsed, surplus passed down the queue, uptake ceilings respected) and cite the gov.uk
source for the six-to-three-month change. This strengthens the answer to R1.3, R1.19, R1.20,
R3.4 and R3.5.

**Note.** The decision to fix is not conditional on what it does to the results. The prototype
exists to catch bugs cheaply and to learn the magnitude for the write-up.

---

## D-006 amendment: the rules apply to every queue-built schedule (2026-12-17, approved)

Answers Claude Code's test report of 2026-12-17 (handoff/D006_schedule_regression.csv,
D006_south_west_100_draws.csv, 10_booster_feasibility_20261217-160857-9cc2b8f2.csv).

**Decision: apply both D-006 rules to all queue-built schedules, not only the younger-first ones.**

D-006's test 1 ("every non-younger-first schedule byte-identical") fails for six scenarios: B1,
A2_central, A3_2027, A3_2037, A4_low_central and A4_high_central. That is not a bug. The minimum
interval also binds slightly in the JCVI-built schedules, which contain a few boosters given
sooner than three months after the second dose (0.5% of boosters in B1, 0.15% or less in the
others; South West B1 admissions move 0.02%). Applying the rules everywhere is right because:
- Every scenario that changes is built by our own queue algorithm. The schedules that reconstruct
  the real rollout (A1 and the other observed-order runs) already comply and do not move, so no
  historical fidelity is lost. C1 is unchanged too.
- B1 is the reference for the D-004 headline contrast. Leaving it on the old rule while
  A2_central uses the new one would build the two sides of the headline number differently.
- C1 vs C2 is the central prioritisation comparison (R1.19, R1.20, R3.5). Applying a feasibility
  fix to one arm only is the confound D-004 exists to prevent, and since the fix helps C2 it would
  also invite the charge of special pleading.

**Test 1 is replaced.** Observed-order schedules (A1 and the rest) must stay byte-identical, which
they already do. Queue-built schedules are expected to change; report by how much.

**Leftover doses carry over in stock**, as implemented. Real supply is not destroyed at the end of
each day, and sircovid's `vaccine_catchup_fraction = 1` already works that way. Discarding them
would waste a further 0.1-0.6M doses and is a different, worse assumption.

**Correction to D-006's evidence table.** It conflated two quantities. "Had to wait at some point"
and "never given" are different:

| Scenario | Boosters delayed | Never given | Never given as % of supply |
|---|---|---|---|
| C2 | 7.2% | 1.82M | 5.8% |
| C3 | 2.7% | 0.71M | 2.0% |
| C4 | 5.9% | 1.33M | 4.2% |

**Measured effect of the fix** (South West, 100 paired draws): C2 admissions -0.2% (-0.7, 0.3),
C3 +1.6% (0.7, 2.4), C4 +2.3% (1.3, 3.4); all deaths -0.1%, +0.5%, +0.6%. D-006 expected the
wasted boosters to be inflating the harm from younger-first. They were not. C2 still shows 19%
more admissions and 13% more deaths than C1 in this region, so the younger-first finding holds and
now rests on a clean comparison. The C2 - C4 contrast still shifts by about 2.5 percentage points,
because C4 rises while C2 barely moves.

**Unused boosters rise** even though none are stuck: C2 2.3M, C3 3.2M, C4 3.5M, against 1.5M, 0.5M
and 1.4M without the interval rule. Ages 15-49 are at their uptake ceilings and many people aged
50-69 have had no second dose or too recent a one. The SI must name the minimum interval as the
main cause, and task 10 must keep reporting "stuck with an ineligible group" separately from
"supply exceeded willing, eligible demand".

**Scope.** Nine scenarios re-run: C2, C3, C4 plus the six above. 63 simulation jobs, then 07, 08,
09 and 10 again.

---

## D-007 The "after Step 4" argument is withdrawn; concede the policy point openly (2026-12-17, approved)

**Decision.** The revision no longer claims that most of the excess burden accrues after
19 July 2021, when restrictions had been lifted. That claim is withdrawn from the plan, the
response letter and the collaborator summary. It is replaced by the modelling objection alone,
the occupancy evidence, and an open concession.

**Why.** The first full decomposition (07 20261217-135702, England, A2_central vs A1) gives the
excess by period:

| Share of excess | pre_delta (to 31 May 21) | delta (Jun-Nov 21) | omicron (Dec 21-Feb 22) |
|---|---|---|---|
| Admissions | 53% | 13% | 34% |
| All deaths | 82% | 8% | 11% |

Four-fifths of the excess deaths fall in the period containing all three national lockdowns.
Claude Code's cut at 19 July gives 36-41% of excess admissions and 16-19% of excess deaths after
that date, consistent with the table. The claim is not rescuable by the pending re-runs.

**The argument to use instead** (R3.2, R1.25), in three parts:
1. The modelling objection, which was always the real reason and is unaffected: the fitted
   transmission rate combines policy, behaviour and seasonality in one time-varying term estimated
   against what happened. Re-timing interventions needs a behavioural model the data cannot
   identify, so any adaptive-trigger result would report our assumptions, not evidence.
2. Quantify the input such a policy would respond to: hospital occupancy on each date restrictions
   were imposed or eased, both populations, with days-earlier-to-threshold (task 09).
3. Concede the direction openly: because most of the excess accrues while restrictions were in
   force, a responsive policy would plausibly have averted part of it, at the cost of acting
   earlier or sustaining restrictions longer. The estimate is the burden ageing adds under the
   policy actually followed, not an unavoidable burden. Frame the conclusion as burden that must
   be either absorbed as illness or averted by additional restriction.

**Nothing wrong has reached the journal.** The editor email in the plan was never sent; on
Melinda's advice only a short query about Referee 2's missing report went on 16 December.
Internal documents carrying the old claim (plan doc pushback table and email draft,
docs/COVID2047_revision_plan_summary.docx) are corrected as part of this decision.

**Related finding: the headline mechanism has changed** (provisional until B1 and A2_central
finish re-running under D-006). Same decomposition, England, excess attributed by link:

| Link | Admissions | All deaths |
|---|---|---|
| Population size | 32% | 24% |
| Age composition | 45% | 70% |
| Vaccine supply and timing | 23% | 6% |

In the Delta period the vaccine supply and timing link is slightly negative for deaths, and 83%
of the age-composition term is pre-Delta. The submitted paper's claim that vaccine allocation
dilution is the primary driver, amplified during Delta, is not supported. This follows from
D-001 to D-003, which removed a queue that had been under-vaccinating every age band by 3-16
points and so inflated the apparent dilution effect. Note that this link is the JCVI queue
against the scaled-by-age allocation, not the effect of vaccination as a whole; B4 measures that.

Consequence: the Results, Abstract and Discussion need rewriting rather than renumbering. The
result is stronger, not weaker, because the dominant term arises in the pre-vaccine first wave and
cannot be explained away as a vaccine-scheduling artefact. Pablo should be told before the
re-runs land.

---

## D-008 Reconnect contact matrix: treatment C primary, A as the reported sensitivity (2026-12-17, approved)

**Background.** 57% of Reconnect's contacts (66,879) are aggregate "mass contact" reports carrying
only a broad band (0-17, 18-64, 65-91), mostly at "other places". A contact matrix needs an age
for each contact, so they must be dropped or placed. Claude Code tested three treatments
(handoff/D1_contact_intensity_vs_polymod.csv, per-capita rate relative to POLYMOD):

| Treatment | 70-74 | 75-79 | 80+ |
|---|---|---|---|
| A exact ages only (survey authors' approach) | 1.47 | 1.51 | 1.48 |
| B all contacts, uniform within band | 1.12 | 1.34 | 1.44 |
| C all contacts, empirical age mix within band | 1.25 | 1.31 | 1.09 |

70-79 is robust across treatments. 80+ is not, and 80+ is the group the paper rests on.

**Decision 1: build D1 on treatment C, and report A as a sensitivity.** B is rejected: spreading
65-91 contacts uniformly by single year gives ages 80-91 about 44% of the band against a
population share near 27%, so it over-weights the oldest. A discards 57% of real contacts
unevenly by age (10-14-year-olds lose two-thirds of their contacts, over-80s only a quarter),
which after normalisation inflates older ages relative to children.

**Decision 2: C leads, not A.** Higher 80+ contact concentrates transmission in the
highest-severity group, so A yields the *larger* ageing effect. Leading with C makes the headline
the conservative number and A the "if anything, larger" sensitivity. A referee who prefers the
survey authors' approach then only strengthens the result.

**Decision 3: place the aggregate contacts deterministically, not by seeded random draw.** Split
each aggregate contact fractionally across ages in its band, in the proportions observed among
the exact-age contacts of that band. Same expectation as the seeded draw, no Monte Carlo noise,
no seed to document, reproducible by anyone from the published data.

**Decision 4: no unscaled run.** Normalising to POLYMOD's dominant eigenvalue is required, not
stylistic: beta(t) was fitted with POLYMOD contacts, so dropping the normalisation changes R0, the
baseline stops reproducing the observed epidemic, and the validated-replay property is lost. The
comparison would confound a change of mixing structure with a change of R0, and the result (less
contact gives a smaller epidemic) is arithmetic rather than a finding. Report the intensity
instead: 8.87 contacts per participant against POLYMOD's 11.74, eigenvalue ratio 0.78. That is
what R1.5 asks for and costs no runs.

**Scope.** D1 on treatment C: 3 scenarios (D1_2020, D1_2020_jcvi, D1_2047), 21 jobs. Treatment A
as sensitivity: the same-rule pair (D1_2047, D1_2020_jcvi) is sufficient, 14 jobs; the full set is
21 if preferred.

**Corrections required before anything is cited.**
1. The claim that 80+ is "roughly 5% of the 65+ population" is wrong: it is about 27% (2.8M of
   10.4M in England). B still over-weights the oldest, by about 1.6x rather than 9x.
2. See the write-up requirements below: the intensity-versus-structure wording is the one that
   must not be got wrong.

**Write-up (also recorded in docs/writing_notes.md).**
- State overall intensity and relative structure together, every time. Reconnect participants
  aged 70-74 report 4.82 contacts a day against POLYMOD's 7.82: older people report *fewer*
  contacts now. The normalised matrix puts 70-74 at 1.25x POLYMOD because overall intensity fell
  about 22% and, within that smaller total, older adults hold a larger share than POLYMOD's
  extrapolation assumed. Saying only that contemporary data show "higher contact among older
  adults" contradicts the raw data and Referee 1's premise in R1.8, and will read as spin.
- Report the Reconnect participant and contact counts by age in the R1.7 table, and say plainly
  that 80+ (164 participants, 782 contacts) is the thinnest row and the one the paper leans on
  hardest.
- Quote POLYMOD's identical per-capita rate of 15.909 for 70-74, 75-79 and 80+ as a checkable
  demonstration of the copying artefact being fixed (R1.7, R3.3).
- Note in the Discussion that modelling a pandemic under contemporary contact intensity would
  require re-fitting transmission, and is a separate study.

## D-008 amendment: within-band allocation is the empirical age mix, not population share (2026-12-17, approved)
 
**Why this amendment exists.** D-008 decision 3 specifies that each aggregate contact is split
across ages in its band "in the proportions observed among the exact-age contacts of that band".
The task message sent to Claude Code instead said to split by each single year's share of the band
population. That was an error in the task message, not in D-008. Claude Code built the
population-share version, spotted the conflict and stopped before submitting to BMRC. D-008
decision 3 stands unchanged; the population-share build is to be replaced.
 
**The two builds.** Per-capita contact rate relative to POLYMOD, England:
 
| Within-band allocation | 70-74 | 75-79 | 80+ | 75-79 -> 80+ step |
|---|---|---|---|---|
| Empirical age mix (D-008, adopted) | 1.25 | 1.31 | 1.09 | -19.8% |
| Population share (rejected) | 1.27 | 1.36 | 1.17 | -14.2% |
 
**Reasons for the empirical mix.**
1. Allocating in proportion to population makes the per-capita rate flat across the band by
   construction (contacts proportional to N, so contacts/N constant). The aggregate band is 65-91,
   spanning 65-69, 70-74, 75-79 and 80+, and a large share of all contacts are aggregate. The
   build would therefore assume equal per-capita contact from 65 to 91 — POLYMOD's copied-down
   70+ artefact over a wider age range, which is the assumption D1 exists to remove and which
   R1.7 asks us to fix.
2. The contact's exact age is missing data. The defensible imputation is the observed conditional
   distribution of that variable within its band, not a population marginal that is not a
   distribution of contacts at all.
3. Aggregate reports are mass contacts at "other places", i.e. strangers. The oldest ages, and
   care-home residents in particular, are present there at well below their population share, so
   population weighting over-allocates aggregate contacts to them. The empirical mix errs in the
   same direction as that selection; population weighting errs against it.
4. Consistency with decision 2: C leads *because* it is the conservative ordering. Population
   weighting raises 80+ contact and so enlarges the ageing effect. Preferring it while citing
   conservatism as the reason for C over A would be incoherent.
 
**No extra runs.** The population-share 80+ row (1.169) lies between empirical C (1.093) and
treatment A (1.484), much nearer C, and the A sensitivity already brackets it by a wide margin
(dev-config all-deaths ageing ratio 3.64 under C against 5.09 under A). The referee response
should state that both within-band allocations were tested and both fall inside the range spanned
by the reported sensitivity. Keep the numbers above for that purpose.
 
**Open question for Claude Code.** Whether the empirical mix is estimated globally or conditional
on participant age. Contact is strongly age-assortative, so a single global mix flattens
assortativity in the aggregate portion — a different distortion in the other dimension of the
matrix. Report which was built, and if global, say what conditioning on the participant's reported
band would cost in sample size before changing it.
 
**Flag raised by the dev-config results, not yet a decision.** `handoff/D1_dev_config_south_west_20_draws.csv`
gives the all-deaths ageing ratio as 1.77 under POLYMOD and 3.64 under Reconnect C
(non-overlapping intervals: 1.42-2.28 against 2.71-4.48), with the attack-rate table showing a
flat ageing multiplier by age under POLYMOD (1.13-1.49) against a steeply rising one under
Reconnect (2.04-2.17 at 60+). Reconnect C roughly doubles the estimated effect of ageing. If that
holds at 2,000 iterations across all regions, D1 is not a sensitivity in the ordinary sense and
the manuscript cannot present it as one. Needs a decision, and Pablo and Melinda should see it.
## D-009 Normalise the Reconnect matrix on the model's reproduction number; matrix built on the scenario population (2026-12-18, approved)

**Two corrections to the D1 implementation, both found by Claude Code's own audit of commit f406fef.**

**1. The contact matrix is built on the scenario's population, not pinned to 2020.** f406fef
asserted that sircovid always builds the POLYMOD matrix from the 2020 population and pinned the
Reconnect matrix to 2020 to match. That is wrong: in a fresh R process, which is every BMRC job,
the cache is empty and sircovid builds from whatever population it is handed, and `transform.R`
hands it the scenario population. As committed, D1_2047 against D1_2020_jcvi would have differed
from the POLYMOD contrast in two ways at once — Reconnect instead of POLYMOD, and a matrix frozen
at 2020 instead of reprojected onto the scenario population. f406fef is reverted; the earlier code
was correct and matches the submitted runs. The test that passed it was itself caught by the rule 5
cache trap: running several scenarios in one process, it compared the hook against a cached 2020
matrix rather than against what a production job builds. Every D1 test from here uses one R process
per scenario, not `clear_cache()`.

Reprojection moves individual matrix cells by about 35% but the dominant eigenvalue by only 0.75%:
it is mostly a redistribution between cells, so structure changes materially while overall
transmissibility barely does.

**2. Normalise on the model's own reproduction number, not the contact-matrix eigenvalue.** With
the contact eigenvalue matched exactly, the model's R in 2020 was still 4.1% below POLYMOD under
treatment C and 2.7% above under A. The model weights transmission by age — children transmit about
40% less than adults — so the next-generation matrix is not the contact matrix, and two matrices
with the same contact eigenvalue but different child shares give different R. Reconnect C puts
relatively more contact in children, hence the shortfall, and that shortfall is why 2020 deaths
came out at 0.89 of the POLYMOD run.

D-008 decision 4 justifies normalising for one stated purpose: to protect the validated 2020 replay,
because beta(t) was fitted with POLYMOD contacts. A normalisation leaving R 4% out does not serve
that purpose. R is linear in the matrix, so a single scalar matches it exactly.

Conditions on the scalar:
- Computed once on the 2020 population and held fixed across every scenario. It is never
  recomputed per scenario: the effect of ageing on R is part of the estimand, and renormalising in
  2047 would scale it away.
- Both scalars reported in the SI. The matrix is scaled to hold the model's R0 fixed, which leaves
  its contact eigenvalue about 4% above POLYMOD's. Matching the contact eigenvalue is the
  conventional choice, so declining it has to be explained rather than discovered.

Rejected alternative: keep contact-eigenvalue normalisation and report the 4% R shift as a
limitation. 4% in R is roughly 11% in deaths, which is not compatible with claiming a validated
replay.

## D-008 amendment 2: rebuilt D1 results; the escalation flag is struck (2026-12-18, approved)

**The flag at the end of the D-008 amendment is withdrawn.** It reported that Reconnect C roughly
doubled the ageing effect (all-deaths ratio 3.64 against POLYMOD's 1.77) and said Pablo and Melinda
should see it. Those figures came from runs built two different ways, per D-009 correction 1, and
are void. Nothing in that paragraph survives; do not quote 3.64 or 5.09 again anywhere.

**Rebuilt dev-configuration results** (south_west, 20 shared draws, both arms built identically,
model-R normalisation). Same-rule ageing ratios, 2047 against 2020:

| Contact data | admissions | hospital deaths | all deaths |
|---|---|---|---|
| POLYMOD (A2_central / B1) | 1.65 (1.46-1.89) | 1.71 (1.40-2.17) | 1.77 (1.42-2.28) |
| Reconnect C | 1.46 (1.35-1.62) | 1.54 (1.32-1.83) | 1.59 (1.29-1.87) |
| Reconnect A | 1.59 (1.46-1.83) | 1.70 (1.42-2.17) | 1.75 (1.43-2.30) |

D1 is a mild sensitivity, as the plan originally assumed. Correcting POLYMOD's extrapolation
*reduces* the estimated ageing effect by about 10% under C and leaves it effectively unchanged
under A, with intervals overlapping the headline heavily.

**Decision 2's ordering survives but its rhetoric does not.** C still gives a smaller ageing effect
than A, so C-before-A stands. But decision 2 called A the "if anything, larger" sensitivity and said
a referee preferring the survey authors' approach "only strengthens the result". Both C and A now
sit at or below the POLYMOD headline, so A merely matches it rather than exceeding it. Do not write
the strengthens-the-result sentence into the response to referees.

**2020 replay is preserved for deaths, not for admissions or infections.** Reconnect C against the
POLYMOD run in 2020: all deaths 1.02, hospital deaths 1.04, admissions 1.11, infections 1.12. One
scalar cannot match more than one quantity, and D-009 chose R and therefore deaths. The phrase
"validated replay" belongs to the POLYMOD arm only; the D1 arm is an R-matched counterfactual whose
admissions sit about 11% above the fitted baseline, reflecting the higher contemporary contact at
70-79. This must be stated, because a referee comparing replay figures will see it.

**Mechanism, and it is the artefact being corrected.** The reduction does not come through R:
ageing raises R by 0.77% under POLYMOD and 0.04% under Reconnect C. It comes through the age
distribution of infection. The 2047/2020 infection multiplier under Reconnect falls below 1 at the
top — 0.95 at 75-79 and 0.88 at 80+ — against POLYMOD's 1.15 and 1.19. Reconnect's per-capita
contact drops steeply above 80, so as the population ages the oldest become a larger share while
staying weakly connected, and infection per head among them falls. POLYMOD's copied-down 70+ rate
keeps them as connected as 70-74, so infection per head rises. The extrapolation artefact therefore
has a predictable direction: it overstates how much infection reaches the oldest in an older
population. That is a finding for R1.7 and R3.3, not merely a sensitivity.

**The open question is answered: the within-band mix is global, not conditional on participant age.**
Conditioning would rest on tens of contacts in the older cells (handoff/D1_within_band_weights.csv).
The reason is sound, but the choice has a direction that must be disclosed: the global mix is
estimated 65% from the 65+ contacts of participants aged 50 and over (2,819 of 4,338), while 74% of
the aggregate contacts it is applied to come from participants under 50 (7,772 of 10,529). Contact
is age-assortative, so older participants' 65+ contacts skew older within 65-91, and the global mix
is therefore expected to over-allocate younger participants' aggregate contacts toward the oldest
ages. That bias pushes Reconnect's ageing effect up, i.e. toward POLYMOD, so the present build
understates the gap rather than exaggerating it. Required before this is cited: a static comparison
of the mix estimated from under-50 participants against that from 50+ participants, to size the
bias. No model runs needed.

**Outstanding before production.** D1 is not yet in `run.R` or the figure tasks, and the matrix is
not yet saved as an SI figure (R1.7 asks to see it). Separately, the Fig3 and Fig6 configs still
query the retired `vaccine_assumptions` parameter; per the 02/03 `latest(parameter:...)` contract
they will either fail or silently match the wrong 02 run, so they must be fixed before any figure
is regenerated.

## D-010 Module E: E2 is a susceptibility scenario, E3 carries the admission gradient only (2026-12-18, approved)

Supersedes the Module E rows of `docs/revision_plan.md`, which have been corrected in the master
plan doc on claude.ai to match this entry.

**1. E2 is redefined from a severity scenario to a susceptibility scenario.** The plan distinguished
E2 ("2009-like: relatively higher in children and younger adults") from E3 (U-shaped). That
distinction does not survive the England evidence: Presanis et al. 2011 find the 2009 case-severity
ratios are U-shaped, which is E3's shape. What marked 2009 out was who was infected — an infection
attack rate of 29.5% in 5-14-year-olds against 0.8% in the over-65s, from pre-existing immunity in
older people. That is susceptibility, not severity. E2 is therefore implemented as POLYMOD rows
scaled by relative susceptibility (1.96 for the young, 0.17 for older adults; Cauchemez et al. 2009,
doi 10.1056/NEJMoa0905498), renormalised so the model's 2020 R is unchanged. The severity option
`flu_2009` is retired.

Both values verified against the source: Cauchemez reports relative susceptibility 1.96 (95% CrI
1.05-3.78) for household contacts aged 18 or younger against those 19-50, and 0.17 (0.02-0.92) for
contacts older than 50, with infectivity not varying by age. Applying susceptibility only, and not
infectivity, is faithful to that source.

**2. E2 and E4 are split.** E4 applies the child elevation without the over-50 reduction, so the two
together separate "children are more susceptible" from "older people are already immune". Reported
as two scenarios, not one.

**3. E3 imposes the admission gradient alone.** The published influenza admission and death curves
cannot both be imposed in this model. Influenza mortality is more concentrated in the oldest ages
than COVID's; relative to the admission curve the Dutch case-fatality curve is 2.75 times as skewed
at 80+, and because every death here flows from a severe case, imposing both needs a
death-given-severe multiplier of 2.75 at 80+, which puts p_G_D at 1.92 — impossible for a
probability. E3 therefore imposes the admission gradient and lets deaths follow through the fitted
pathway.

**4. The earlier static finding is withdrawn.** An earlier note said influenza-like severity leaves
the ageing effect on deaths unchanged or slightly higher, from a static reweighting giving 1.78
against COVID's 1.68. That used the Dutch death curve, which point 3 shows is not implementable.
Do not quote 1.78. In the dev configuration E3's deaths ratio is indistinguishable from COVID's.

### Review findings from the planning chat, to resolve before production

Verified independently: the total-admissions normalisation is exact (reweighted A1 2020 admissions
480,341 against 480,343 baseline, ratio 1.0000); the E3 multiplier is exactly proportional to
`flu_admission_rate / covid_admissions_per_infection` (implied constant 3.4721e-4 to 3.4726e-4
across all 17 groups); and both Cauchemez values and the Presanis attack rates match their sources.
Four problems follow from that proportionality, and two from the age bands.

**(a) E3's gradient is a population-burden gradient, not a severity gradient.** Because the
multiplier is proportional to the Matias rate divided by the model's own admissions per infection,
E3's realised admissions per infection comes out proportional to the Matias rate itself — and that
rate is per 100,000 *population*, which is attack rate multiplied by per-infection risk. Influenza
attack rates are much higher in children, so E3 attributes influenza's attack-rate gradient to
severity. This is the same conflation that justified redefining E2, arriving through the
denominator. E3 remains a well-defined model experiment — the gradient of severity by age is
genuinely what changes in the model — but it must not be described as "influenza severity", and the
SI must say the target curve embeds both ingredients. If an England age-specific seasonal influenza
attack rate can be sourced (Flu Watch is the obvious candidate), deflating the Matias rates by it
would give a cleaner severity curve; if not, the scenario stands with the description corrected.

**(b) E3 removes the severity step at the top of the age range.** Matias' top band is 75+, so
75-79 and 80+ both take 252 per 100,000 and E3's realised admissions per infection is identical in
the two (0.0875 against COVID's 0.0945 and 0.1892 — a 2x step under COVID, none under E3). Since
almost all of the 2047 population growth is in those groups, flattening severity there must reduce
the ageing effect on admissions mechanically, and E3's 1.34 against COVID's 1.53 is the one result
that separates. Required before that result is quoted: because severity overrides do not change
transmission, this is a desk calculation — reweight the existing per-draw infections with a variant
of E3 that preserves COVID's 75-79 to 80+ step and report how much of the 1.34 survives. A paper
whose central argument is that coarse top age bands create artefacts cannot rest a finding on a
severity curve with a flat 75+ band without saying so.

**(c) E2's age boundaries do not match Cauchemez's, which `contacts.R` documents.** Cauchemez's
groups are 18 and under, and older than 50; E2 applies 1.96 to 0-19 and 0.17 to 55+, leaving 50-54
at the adult reference although four of that band's five years are over 50. Both choices are stated
in the code comments, so this is a choice to report rather than an error, but the 50-54 one
under-applies the older-age immunity that is E2's whole point and belongs in the SI alongside the
values. One small correction to the comment: it says 15-19 is assigned to the 18-or-under band on
"3 of its 5 years", where ages 15 to 18 make it 4 of 5.

**(d) E2 has not been validated against what it is meant to reproduce.** The susceptibility is
correctly applied to ROW i of the transmission matrix, which is the rate at which group i acquires
infection, and `contacts.R` states that rationale explicitly; an earlier version of this entry
questioned the dimension and was wrong. What is still missing is face validity. E2's entire
justification is 2009's infection pattern, so the check that matters is the realised attack rate by
age: does it move toward 29.5% in school-age children and near-zero in the over-65s? The dev run
already exists, so this is a table, not a new run.

**(e) The susceptibility values are point estimates with very wide credible intervals** (1.05-3.78
and 0.02-0.92, the latter spanning almost no reduction to near-total). E2 and E4 are illustrative
scenarios, not estimates, and the SI must say so.

**(g) Two misleading names in `contacts.R`.** The function `ngm_eigenvalue()` computes
`eigen(population * m)`, which is the population-weighted contact eigenvalue and not the
next-generation matrix: the NGM is `diag(w * N) %*% m`, and the real normalisation in `transform.R`
uses that. Its result is then stored as `scale_contact_eigenvalue`, which is retained for reporting
only and no longer applied. So one name overstates what it computes and the other understates it.
Rename both. The f406fef episode came from a comment that asserted something the code did not do,
and this is the same failure mode waiting to happen.

**(f) Citation precision.** The explicit "u-shaped" characterisation of the 2009 case-severity
risks appears in Presanis et al. 2014 (Ann Appl Stat, doi 10.1214/14-AOAS775), currently listed as
consulted-but-unused. Check which paper the SI should cite for that statement before it is written.

**Framing that follows.** The defensible claim for ED.1 and R3.6 is about the model, not about
influenza: changing the age gradient of severity moves the ageing effect, while changing the age
gradient of susceptibility barely does. That claim is robust to how E3's particular curve was
derived, and it is the sharper answer. Do not claim that an influenza-like pathogen would show a
smaller ageing effect until (a) and (b) are resolved.

## D-008 amendment 3: production D1 results; the contact-data range is a main result with its own figure (2026-12-18, approved)

**Supersedes the dev-configuration figures in D-008 amendment 2 and in handoff/README_D1_contacts.md.**
Those were 20 draws in one region. The production run is 2,000 draws across all seven regions and
England (06 runs 20261218-075913/14; 07 20261218-090004-ca65c506).

**Corrected numbers.** Same-rule ageing ratios, England, total period:

| Contact data | admissions | all deaths | excess deaths |
|---|---|---|---|
| POLYMOD (A2_central) | 1.47 (1.41-1.54) | 1.64 (1.51-1.77) | 99,200 |
| Reconnect C (D1_2047) | 1.33 (1.28-1.37) | 1.41 (1.32-1.51) | 64,200 |
| Reconnect A (D1A_2047) | 1.44 (1.39-1.48) | 1.57 (1.49-1.66) | 78,300 |

Paired against POLYMOD, Reconnect C gives all deaths x0.86 (0.78-0.95) and admissions x0.90
(0.85-0.95), in the same direction in all seven regions and all three periods. A is not
distinguishable from POLYMOD (x0.96, 0.87-1.05). C and A differ from each other (x0.90, 0.83-0.98).
Mechanism, 80+ infections per person 2047 against 2020: POLYMOD 1.05, C 0.84, A 0.99; excess deaths
at 80+ 78,700, 48,100 and 78,300.

**The characterisation "a mild sensitivity, about a 10% reduction" is withdrawn.** At production
scale Reconnect C removes about a third of the excess deaths. The ratio shift looks modest because
the paper's quantity is the excess, which is (ratio - 1): 0.64 against 0.41.

**Corrected 2020 replay.** R-matching holds the total but not the time course. D1_2020 against A1,
all deaths: total 1.00 (0.93-1.08), but pre-Delta 0.96, Delta 1.23 (1.14-1.31), Omicron 1.12
(1.04-1.19); peak ICU 0.74 (0.57-0.97); admissions 1.06; infections 1.08. D1A_2020_jcvi against B1,
all deaths 1.11 (1.03-1.20). The earlier claim that the replay is "preserved for deaths" holds only
for the period total and must be stated that way.

**Decision: POLYMOD stays the primary estimate, and the contact-data range is reported openly as a
main result with its own figure.** Not a supplementary sensitivity.

- POLYMOD remains primary because beta(t) was fitted with POLYMOD contacts, so it is the internally
  consistent arm and the only one that reproduces the observed epidemic's time course.
- The range is stated in the abstract: ageing raises deaths by 41-64% depending on which contact
  survey is used. It appears in the Results in its own right, not only as a robustness note.
- It gets a figure (the robustness forest plot already planned as Fig. 5): one row per assumption
  set, point and 95% interval on the ageing ratio for all deaths, the primary estimate marked, and
  a column of excess deaths beside each row so both metrics are visible at once. Reconnect C and A
  both appear as separate rows, because they differ from each other.
- Framed as a finding, not a caveat: POLYMOD's copied-down 70+ contact rate overstates how much
  infection reaches the oldest in an older population, and the size of that overstatement is itself
  worth reporting. This is the substantive answer to R1.7 and R3.3.

**Metric discipline.** The shift reads as modest in ratios and large in excess deaths. Both are
reported together everywhere the comparison appears, in the abstract, the figure and the text. The
choice of metric must never be what makes the inconvenient number look small.

**Consequence for the within-band placement.** Because C and A are distinguishable, how the
aggregate contacts are placed is now a front-page methodological choice, not an SI detail. The
two-group conditional mix and its rationale (D-008 amendment, D-008 amendment 2) belong in the
Methods, with the global-mix and population-share variants named as tested alternatives.

## D-008 amendment 4: the within-band mix is two-group conditional (2026-12-18, approved)

Recorded late. D-008 amendment 2 answered the open question with "the mix is global, not conditional
on participant age", which was true when written. It was then changed: Claude Code measured the two
sub-mixes, the planning chat recommended the conditional version, Thom approved it, and commit
582a3f8 implemented it. No decision entry was written at the time, so amendment 2 has been the
standing record since and is wrong on this point. The implemented behaviour is the two-group
conditional mix.

**What is built.** The within-band age mix is estimated separately for participants under 50 and
participants aged 50 or over, and each group's aggregate contacts are split by its own mix. Counts
behind the two groups: 1,519 and 2,819 individually reported contacts aged 65+. Finer conditioning
remains rejected as too thin.

**Why.** The global mix was estimated 65% from the 65+ contacts of participants aged 50 and over
(2,819 of 4,338) while being applied to aggregate contacts that are 74% from participants under 50
(7,772 of 10,529). Contact is age-assortative, so the global mix over-allocated younger
participants' aggregate contacts to the oldest ages. The 80+ share of the band differs by about half
in relative terms between the two sub-mixes (0.155 against 0.234). The change is small in the matrix
(R-matched 80+ rate 1.130 to 1.087 of POLYMOD; scalar 1.3328 to 1.3259) and moves the result away
from POLYMOD, so adopting it costs us something, which is the strongest argument for it.

**For the write-up.** The global mix and the population-share allocation are both named as tested
alternatives. Because C and A are distinguishable at production scale (D-008 amendment 3), this
belongs in the Methods rather than the SI.

## D-010 amendment: three of the planning chat's five review items resolved against it (2026-12-18, approved)

Claude Code worked through the review findings in D-010. Three outcomes correct the record. The
answers are in docs/progress_log.md under "Answers to the planning chat's review of the same day".

**Finding (b), the flat 75+ band, is withdrawn.** D-010 predicted that E3's flat 75-79/80+ severity
would mechanically damp the ageing effect on admissions and might account for the one result that
separates from COVID, and told nobody to quote that result until it was sized. It was sized, by
reweighting the England production per-draw infections, and the prediction was wrong. Admissions
ageing ratio: COVID 1.438, E3 as built 1.279, E3 with the 75+ band un-flattened to COVID's own
within-band ratio 1.293, E3 with every band un-flattened 1.291. **91% of the gap survives
un-flattening the top band and 92% survives un-flattening all of them**, so E3's separating result
is not an artefact of the coarse top band and its specification stands. The result may be quoted.
The flat band is still disclosed in the SI, but as a limitation rather than an explanation.

Note on the reason, not the result: the committed log, README and code comment explain the 91% by
saying 75+ holds few infections (3.1% in 2020, 4.5% in 2047). That is true but is not the
explanation, because 75+ holds 37.5% of COVID admissions and 21.9% of E3's. The gap comes from the
between-band contrast and, above all, from the child end: E3 puts 34.9% of 2020 admissions in the
under-20s against COVID's 4.5%, and infections in the under-15s barely grow by 2047. The wrong
reason needs correcting wherever it is committed.

**Finding (f), the U-shape citation, is withdrawn.** The "clear U shape" wording was verified
verbatim in Presanis et al. 2011 (doi 10.1136/bmj.d5408). The citation as originally written stands
and 2011 is the paper to cite. D-010's claim that the wording belonged to the 2014 paper was wrong.

**Finding (c) applies to `contacts.R` only.** Ages 15 to 18 are 4 of the 15-19 group's 5 years, now
corrected there. The separate "3 of 5" in `severity_profiles.R` is correct and must be left alone:
Matias' band is 5-17, not 18 and under. Do not propagate the correction.

**Findings (a), (d), (e) and (g) stand and are actioned.** E3 is no longer described as "influenza
severity" anywhere in the code or `scenarios.csv`, and `severity_profiles.R` now states that the
realised admissions per infection is proportional to a per-100,000-population rate and so embeds
influenza's attack-rate gradient. `ngm_eigenvalue()` is renamed `unweighted_contact_eigenvalue()`
and `scale_contact_eigenvalue` to `scale_unweighted_contact`, with a regression confirming identical
values in all seven regions. E2 face validity is measured (below).

**Flu Watch deflation is an open question again, not closed.** The committed text says age-specific
influenza infection rates could not be sourced to deflate the Matias curve, because Flu Watch
publishes them only in a figure. That was written after reading the main paper only; the
supplementary appendix tabulates seroconversion rates by age in Tables S4 and S5. The committed
statement in `severity_profiles.R`, the README and the log is therefore wrong and must be corrected
whatever is decided. Whether to deflate E3's curve is now a live choice, and it matters more than
it did: the child end is where the conflation bites, and deflating could shrink E3's effect
noticeably. **Treat E3 as provisional until this is settled.** The appendix's known weaknesses — no
serology below age 5, the 5-15 rate applied to the whole 0-15 population, and bands coarser than
Matias' at both ends — are reasons to report the deflated curve as an alternative rather than to
dismiss the source.

**E2 face validity: reproduces the 2009 signature, overshoots at both ends.** Realised attack rate
by age in the dev run, each age relative to its own run's all-ages rate, against Presanis Table 4
under the same normalisation. 65+: England 2009 0.07, POLYMOD 0.38, E2 0.04. 5-14: 2009 2.63,
POLYMOD 2.30, E2 3.54. 45-64: 2009 0.57, E2 0.28. So E2 does move the infection distribution toward
2009's shape, which is what it exists to do, but the older-age reduction bites too hard and too
young. Cause: Cauchemez's reduction applies from age 50 while England's 2009 drop was concentrated
at 65+.

**Open question, not yet decided: should E2's reduction start at 55 or 65?** The planning chat's
recommendation is to build the 65+ variant and compare before choosing, rather than change blind.
The direction is predictable, because the reported figures are relative to each run's own all-ages
rate: lifting the reduction off 55-64 raises that denominator, which should pull the 65+ figure up
toward 2009's 0.07 and the children's figure down toward 2.63, so one change may close both
overshoots. Claude Code's caveat that the boundary may not explain the child overshoot is probably
too pessimistic for that reason. Do not invent a graded or intermediate value for 50-64: with
Cauchemez's 0.17 carrying a credible interval of 0.02-0.92 there is no basis for one, and tuning a
free parameter to the target would turn a scenario into a calibration. Whichever boundary is chosen,
the other is reported in the SI with its numbers, and E2 is described as reproducing 2009's infection
*pattern* rather than as an estimate of 2009.

## D-011 The decomposition is reported as full three-factor Shapley values (2026-12-19, approved)

**Problem.** Figure 3 panel A decomposes the excess as a sequential chain: size, then age structure,
then vaccine supply and timing, with a fourth bar closing the gap between A1 and B1. A sequential
decomposition is path-dependent. Each bar is "the further effect of this change, given the ones
already made", and a different order gives different bars. Thom pushed on this and was right to.

**The specific reason it matters.** The order currently used is the one most favourable to our own
conclusion. In a multiplicative illustration with factors of 1.14 (size), 1.45 (age) and 1.04
(vaccine) on a baseline of 100, the size component takes the values 14.0, 20.3, 14.0, 21.1, 14.6
and 21.1 across the six orderings. The minimum, 14.0, occurs exactly when size is applied first,
which is what the chain does. Our headline is that age structure dominates size, so we are printing
the split that flatters it. A referee looking for a weak point would look here first.

**Decision: report Shapley values over all three factors.** A Shapley value is the average of a
factor's marginal contribution across every ordering of the factors. It is the unique attribution
that is order-free, sums exactly to the total, gives equal factors equal shares and gives nothing to
a factor that contributes nothing. Three factors give 3! = 6 orderings, but only 2^3 = 8 model runs,
because orderings share corners.

The eight corners, by which factors are switched on:

| Corner | Scenario | Status |
|---|---|---|
| none | A1 | exists |
| size | B3 | exists |
| age structure | — | **build** |
| vaccine | B1 | exists |
| size + age | A2_scaled_by_age | exists |
| size + vaccine | — | **build** |
| age + vaccine | — | **build** |
| all three | A2_central | exists |

**Three new scenarios, about 21 jobs.** Definitions, following the existing supply/allocation
grammar:
- **age structure alone**: the 2047 age structure at the 2020 total population, supply
  `scaled_by_age`, allocation `observed`.
- **size + vaccine**: B3's population (2020 age structure at 2047 regional totals), supply
  `scaled_total`, allocation `jcvi`.
- **age + vaccine**: the age-structure-alone population, supply `scaled_total`, allocation `jcvi`.

**Why full three-factor rather than two.** An earlier recommendation was to hold the vaccine step
last and average only over the two orderings of size and age structure, which needs one new scenario
and is the exact Shapley value for those two. The toy shows why that is not enough. Holding a factor
last applies it to the largest base, so it inflates that factor: in the illustration the vaccine term
is 6.6 held last against 5.3 under full Shapley, 26% larger. The demographic terms barely move
(about 2%), so the two-factor version would have been adequate for the contested claim, but it
biases the vaccine term upward and the full version costs only two scenarios more than the plan
already had. The qualitative conclusion is not at risk either way: age structure beats size in every
ordering, overwhelmingly so for deaths.

Note the direction, because it is worth stating in the SI: holding the vaccine step last gives
vaccination the most generous share it can have, and it still loses heavily to age structure. Moving
to full Shapley shrinks the vaccine bar and strengthens the paper's claim rather than weakening it.

**Shapley assumes nothing about functional form.** It evaluates the model at the corners and
averages. The multiplicative illustration above was used only to show the mechanism and to estimate
how much the components would move; the runs supersede that estimate. If burden were exactly
multiplicative the values could be computed on paper and the runs skipped.

**Presentation.** Figure 3 panel A shows Shapley values. The text says "we report Shapley values",
with the definition in Methods and the per-ordering numbers and the corner lattice in the SI. The
sequential chain stays in the SI for transparency, as the diagram agreed for it. This also simplifies
the exposition: it replaces explaining a chain and then defending its order.

**The allocation-rule bar is not a factor** and does not enter the Shapley calculation. It is the
difference between two 2020 scenarios, A1 minus B1, which closes the gap between the chain's starting
point and the headline reference. It stays a separate grey bar (D-008 amendment 2 reasoning, and
Thom's own preference).

**To verify when the runs land.** B3's population must be exactly the 2020 population times a
regional scalar for `scaled_total` and `scaled_by_age` to coincide there, which is what makes the
A1-to-B3 step a clean size step. `population_ref` in `build_schedule()` is sircovid's internal 2020
population while B3 is built in `00_population_projections` from ONS data; confirm they share a base.
The existing arithmetic is reassuring: the size component is 13.9% of A1's admissions and 14.1% of
A1's deaths, against a population growth factor of 1.14.

## D-011 amendment: the grey bar is inside the calculation, and the vaccine factor changes sign (2026-12-19, approved)

Two corrections from the implementation, both raised by Claude Code, plus the outcome of the check
D-011 asked for.

**1. "The allocation-rule bar is not a factor and does not enter the Shapley calculation" is wrong.**
B1 *is* the vaccine-alone corner, because total supply scaling is 1 at the 2020 population, so
`scaled_total x jcvi` reduces to `observed x jcvi`. That makes B1 - A1 the vaccine factor's marginal
contribution in the two orderings where vaccine comes first, carrying weight 1/3. The grey bar, A1 -
B1, then adds the same quantity back with the opposite sign to turn the A1-anchored total into the
B1-anchored one. The sums remain exact, but the grey bar and the vaccine bar are built from the same
difference and the text must not describe them as independent.

**2. The vaccine factor changes sign with the order, and D-011's expectation was wrong.** D-011 said
full Shapley would shrink the vaccine component modestly, about 26% in the illustration. The
production corners already show the two ends: for deaths, -3.9k when vaccine is applied first and
+5.8k when applied last; for admissions, -12.1k first and +48.0k last. The dev-config Shapley value
for deaths is -95 (-372 to 213), essentially zero.

The illustration could not have revealed this. It used multiplicative factors all greater than one,
and such a model cannot produce a sign flip in any ordering. That is a limitation of the toy, not of
Shapley, and it is the one place the toy actively misled.

**What it means.** The flip is a genuine age-structure-by-vaccine interaction. In a 2020-shaped
population the modelled vaccine package slightly reduces burden, because the idealised queue
outperforms the real rollout. In a 2047-shaped population it increases burden, because supply scaled
to the total population does not give a much larger older population the coverage it had before.
Shapley splits that interaction between the two factors, which is what it is designed to do, but it
means the vaccine bar is an average of two opposite effects.

**Presentation.** Shapley values stay the headline, because they are order-free and sum exactly. In
addition:
- show the range across the six orderings alongside each bar, or at minimum state the vaccine
  factor's range in the caption;
- state the interaction in Results as a finding in its own right: the adequacy of a vaccine
  programme degrades as the population ages;
- never let a near-zero vaccine bar be read as "vaccination is irrelevant to the ageing effect".
  Fig. 3D shows it matters during Delta, and the near-zero value is cancellation, not absence.

**3. The B3 check D-011 asked for came back clean, and the brief was wrong about where B3 is built.**
B3 is the model's 2020 population times one scalar per region (1.080 to 1.177), matching to within
0.61 people per age band in the production runs of all seven regions, and `scaled_total` and
`scaled_by_age` differ there by at most 1 dose per cell and 2 per region. So the A1-to-B3 step is a
clean size step, as assumed. B3 is built in `baseline.R` from `sircovid:::sircovid_population()`, not
in `00_population_projections` from ONS data as D-011 stated; the new `ONS_NHS_region_age_only`
population was correctly placed beside it so both share the base that `build_schedule()` divides by.
No new scenario arguments were needed, so the 02 and 03 parameters and the 03 dependency query are
unchanged.

**4. An integer overflow was found and fixed in the new population branch.** Multiplying the age
vector by `sum(population_2020)` before dividing exceeded R's integer range and silently produced
NA populations; computing the scalar first fixes it, and a `stopifnot(!anyNA())` now guards it. The
existing `size_only` branch divides first and was never affected. Worth remembering as a class of
bug: integer times integer in R overflows to NA with only a warning.

**Open before 07 is run over all eight corners.** The five existing corners were produced at commit
cb79c7d, before the Module D and E renames; rebuilding B3 now yields an object differing only in
renamed contact-matrix bookkeeping fields. That was checked at the 02 parameter level. It has not
been checked that 07 reads the five corners' *stored 06 outputs* correctly alongside newly named
ones. Confirm that before running the combined contrasts, and run one existing corner at production
scale in a single region from the current commit and diff it against the stored output.

## D-010 amendment 2: E2's older-adult reduction applies from 50+ (2026-12-20, approved)

**Decision.** In E2, Cauchemez's relative susceptibility of 0.17 applies to the 50-54 band and every
band above it, not from 55+ as built. Flat 0.17, no population weighting of the straddling band. The
under-19 elevation of 1.96 is unchanged. E4 is unchanged, so the E2/E4 pair still isolates
older-adult prior immunity from child susceptibility.

**Why not a weighted 50-54 band.** Cauchemez's group is "older than 50", so a five-year band
straddles the cut and an exactly faithful rendering would be 0.8 x 0.17 + 0.2 x 1 = 0.336 for 50-54.
Thom's call, and the right one: Module E scenarios are **archetypes inspired by historic epidemics,
not reconstructions of specific pathogens**. A weighted straddle is false precision in a scenario
whose susceptibility estimate carries a credible interval of 0.02 to 0.92. 50+ is the nearest whole
band to the source and that is sufficient.

**Why not 65+, which the planning chat had recommended.** The boundary test compared 55+ and 65+
against England's 2009 attack rates by age and found 65+ closer in every band (summed absolute error
1.97 against 2.33). That recommendation is withdrawn. Attack rate is susceptibility multiplied by
contacts, so England's sharp drop at 65+ does not locate the *susceptibility* boundary at 65: people
aged 65+ also have far fewer contacts than 50-64-year-olds. The model already contains the contact
structure, so setting susceptibility to fall at 50 should generate the observed shape; moving the
boundary to 65 would hand-correct something the contact matrix is meant to produce, and would hide
rather than diagnose the discrepancy. Both independent lines of evidence point to about 50:
Cauchemez's ">50", and the pre-1957 birth cohorts who carried cross-reactive immunity and were 52 or
older in 2009.

**The 50-64 mismatch is reported as a limitation, not fixed.** With the reduction from 55, E2 gives
a relative attack rate of 0.28 in 45-64 against England's 0.57, so the model over-suppresses that
band. State it as what it is: a susceptibility reduction measured within households does not
transfer cleanly to population-level mixing. That is a known caveat of household transmission
studies and is more useful to a reader than a tuned boundary.

**Expected direction, flagged in advance.** 50+ applies more immunity than 55+, so E2's ageing
effect will probably dampen further and the Module E finding that older-adult prior immunity
dampens the ageing effect will probably strengthen. The argument above does not depend on that, and
would have been made had it gone the other way, but the result should be reported with the
direction noted.

**Scope.** Re-run E2_2020, E2_2020_jcvi and E2_2047: 3 x 02, 21 x 03, 3 x 04+06, 3 x 05. The 55+
figures are superseded, not kept as a sensitivity; the 65+ variant, which exists only in dev, is
dropped. Supersedes the open boundary question in the D-010 amendment.

## D-010 amendment 3: E3 switches to the Flu-Watch-deflated curve (2026-12-20, approved)

**Decision.** E3's target curve becomes the deflated one: Matias' per-100,000-population influenza
hospitalisation rates divided by Flu Watch's age-specific seroconversion rates, giving a
per-infection severity gradient. Re-run E3_2020, E3_2020_jcvi and E3_2047. E3 as built becomes the
reported sensitivity, the reverse of the previous arrangement. This closes the open Flu Watch
question and E3 is no longer provisional.

Taken against Claude Code's recommendation, which was to keep E3 as built and fix only the wording
on the grounds that E3 then rests on one published source with no imputation, and that deflation
changes neither direction nor significance.

**Why deflate anyway.**
1. **Consistency.** E2 was redefined from a severity to a susceptibility scenario because of this
   exact conflation (D-010 decision 1). Leaving the attack-rate gradient inside E3's severity curve
   while citing that reasoning for E2 is internally inconsistent, and a referee reading both will
   see it.
2. **Module E's design is one pathogen characteristic at a time.** That is what makes E2, E3 and E4
   interpretable as a set, and what supported the conclusion that older-adult prior immunity rather
   than child susceptibility dampens the ageing effect. E3 has to be severity alone for that
   comparison to stand.
3. The result survives: about 72% of the COVID-E3 admissions gap, and the deflated curve is below
   COVID's ageing ratio in every one of the 2,000 draws, as E3 as built is.
4. Thom is not constrained on cluster time, and the wording burden of carrying the conflation
   caveat through the main text, the SI and the referee response is recurring rather than one-off.

**Deflators verified against the source.** Read from `papers/FluWatch_SI.pdf`, Table S4, "Influenza
A and B", unvaccinated, the three pre-pandemic seasons, sample-size weighted. All four match what
was programmed: 5-15 = 2409.32/76 = 31.70; 16-44 = 9043.69/403 = 22.44; 45-64 = 9726.14/501 =
19.41; 65+ = 1062.17/60 = 17.70. Flu Watch genuinely has no band below age 5, so the 0-4 gap is
real and not a transcription error.

**The 65+ deflator must be bracketed before this becomes primary.** Its three seasonal values are
7.69 (n=21), 36.36 (n=10) and 18.52 (n=29), with intervals of 1.73-34.26, 16.40-80.62 and
7.79-44.00 - the rate is essentially unresolved by this dataset. Sample-size weighting gives the
n=10 season 34% of the deflator (363.6 of 1062.17). Dropping that season alone takes the deflator
to 13.97, 21% lower. A lower deflator raises deflated severity at 65+, concentrating burden in the
oldest and pushing E3's ageing ratio toward COVID's, so the uncertainty runs in the direction that
weakens E3's separating result, in the band the paper depends on most. Bracket it as 0-4 was
bracketed, roughly 14 to 21, and report how much of the gap survives.

**Open check, probably immaterial.** Matias reports influenza-A-attributable hospitalisations while
the deflator uses the "Influenza A and B" column, so A-attributable admissions would be divided by
A-and-B infections. The A-only deflators are 28.29, 20.07, 18.27 and 16.03, which run 6-11% below
the A+B values fairly uniformly; since the multiplier is renormalised to preserve total 2020
admissions, only relative shape matters and the curve shifts by at most about 5%. Confirm which
Matias reports, but it will not change the answer.

**Also required before it becomes primary.** Use the primary 0-4 assumption (infected at the 5-15
rate; bracketing it 0.5x to 1.5x left 65-90% of the gap). The SI must state that deflation was
applied, name the imputations, and report that the undeflated version leaves direction and
significance unchanged. Keep the band-mapping warning: Flu Watch's 5-15 takes a 0.2/0.8 blend into
15-19 while Matias' 5-17 takes 3/5-2/5, each correct for its own source and neither to be
propagated to the other.

**Scope.** 3 x 02, 21 x 03, 3 x 04+06, 3 x 05. Even deflated, E3 puts 25.1% of 2020 admissions in
the under-20s against COVID's 4.5%, so it remains a strongly child-shifted archetype and
"influenza-like age gradient in severe disease" stays the right description (D-010 amendment 2's
archetype framing).

## D-010 amendment 4: the two open checks in amendment 3 are closed (2026-12-20, approved)

**The Matias check resolves in favour of what was built.** Table 3 carries no influenza-type label,
but its values are the sums of Table 2's separate A and B rows (5-17: 8 + 12 = 20; 18-49: 13 + 2 =
15, with B zero in the other four bands), so the column is influenza-attributable overall and
pairing it with Flu Watch's "Influenza A and B" is correct. The A-only deflators leave 71.9% of the
gap, identical to A+B. The planning chat's inference that Matias was A-attributable was wrong; the
check was still worth doing, because it converts an assumption into a verified pairing. Two
committed errors were corrected along the way: the comment describing the rates as
"influenza-A-attributable", and the recorded paper title, which is "Modelling estimates of
age-specific influenza-related hospitalisation and mortality in the United Kingdom".

**New limitation for the SI.** Matias' outcome is respiratory disease broadly defined - ICD-10 J
codes plus cough, abnormalities of breathing, non-specific viral infections and sepsis - not
hospitalisation for influenza, and not the same outcome as the model's admission probability, which
is fitted to COVID admissions. This is a mismatch of outcome definition, separate from the
attack-rate conflation. It does not invalidate an archetype but it belongs in the limitations.

**The 65+ bracket, and how to report it.**

| 65+ deflator | admissions ratio | % of admissions gap | % of deaths gap |
|---|---|---|---|
| 13.97 (n=10 season dropped) | 1.34 | 58.0 | 42.8 |
| 17.70 (primary) | 1.32 | 71.9 | 72.0 |
| 20.86 (equal weight per season) | 1.31 | 81.4 | 95.2 |

E3 stays below COVID in all 2,000 draws under every variant, so the direction is safe.

**The 43-95% deaths band is far less alarming than it looks, and must not be reported that way.**
It is a percentage of a percentage: COVID's deaths ageing ratio is 1.60 and undeflated E3's is 1.53,
so the gap being shared out is only 0.07. Across the bracket the deflated E3 deaths ratio moves from
about 1.533 to 1.570 - a spread of 0.037 on a ratio of roughly 1.55. Expressing a small difference
as a share of an even smaller one manufactures instability that is not in the underlying quantity.

Reporting rule that follows: **for deaths, report E3's ageing ratio and its interval, not the
percentage of the gap surviving.** The gap-share framing is fine for admissions, where the gap
(1.44 against 1.28) is large relative to the ratios, and misleading for deaths. Give the 65+
bracket as a range on the ratio.

**E3U costs no jobs.** The undeflated curve survives as E3U_2020, E3U_2020_jcvi and E3U_2047,
pointing at the production runs that already exist, the same pattern as D1/D1A. Registry goes to 43
scenarios. Amendment 3's scope of 21 jobs stands for the deflated re-run alone.

## D-012 Fig. 4 asks how vaccine supply must grow for the 2047 population; six new scenarios (2026-12-22, approved)

**Decision.** Fig. 4 is no longer the C1-C4 supply-by-allocation factorial. It asks how vaccine
provision needs to change for an older, larger population, comparing an attainable goal (grow every
day's doses with total population, +14%) with a much harder one (grow them with each age group).
Replaces the Fig. 4 row in the plan's Figures section. Both Claude Code drafts (runs
20261220-213335-4adfe79c and 20261222-123728-2b17f596) are superseded; keep them, do not delete.

**Baseline.** C1: the 2047 population with the 2020-22 daily doses, re-allocated oldest first.
`A2_observed` (the 2021 schedule repeated age group by age group) is not used in the main figure. It
leaves 80+ first-dose coverage at 51%, and no real programme would stop there.

**Why the earlier drafts were dropped.** They explained a design rather than a finding. Their two
claims were already withdrawn (progress_log, 2026-12-22, third entry).

### What the existing runs show (07 run 20261222-121449-d8ce88fe; England, whole period, means)

| Supply in 2047 | Scenario | Doses vs 2020-22 | Extra deaths over B1 | Extra admissions over B1 |
|---|---|---|---|---|
| As 2020-22, oldest first | C1 | - | 118.8k | 364.6k |
| Grown with total population, oldest first | A2_central | +14% | 99.2k | 221.2k |
| Grown with each age group (placeholder) | A2_scaled_by_age | +20% | 93.3k | 173.2k |

- C1 to A2_central avoids 19.6k deaths (17.1-22.3) and 143.4k admissions (131.1-155.7).
- A2_central to A2_scaled_by_age avoids 5.8k deaths (3.5-8.3) and 48.0k admissions (39.4-56.7), of
  which 31.3k admissions fall in Omicron.
- Pre-Delta deaths are 203-210k under every 2047 programme in the figure, about 80% of the total.
- Putting under-50s ahead of 50-69s costs 29.8k deaths with 2020-22 doses and 5.9k with 14% more.
- Age-scaled supply is front-loaded: about 65% more doses in late December 2020, 50% in
  mid-January 2021 and 44% more in total by 31 January. This is not a doubling: the 80+ group grows
  by 86%, but many early doses went to other groups. Computed in the planning chat from
  `data_vaccination.csv` and regional growth by age; recheck against the built schedules.

**Why new runs are needed.** `scaled_by_age` runs only with `observed` allocation, so the last row
of the table changes supply and allocation together, and is compared with B1 although its own
same-rule reference is A1. It cannot say what age-scaled supply is worth, and the true gain could be
larger or smaller. It is a placeholder until C5 lands and must not be quoted as the supply effect.

### What to implement

New supply options in `build_schedule()`:

1. `scaled_by_age` also allowed with `jcvi` and `younger_first`: scale by age, pool each day's doses
   across ages, then pass them to the queue.
2. `scaled_by_age_even`: observed daily doses times one constant per region, chosen so the total
   equals that region's `scaled_by_age` total, separately for doses 1+2 and for boosters. Same
   number of doses as option 1, with the 2020-22 timing.
3. `scaled_total_plus30`: `scaled_total` x 1.3 every day, about +48% on 2020-22. Tests whether the
   benefit levels off.

| ID | Supply | Allocation | reference_id | same_rule_reference_id |
|---|---|---|---|---|
| C5 | scaled_by_age | jcvi | A2_central | B1 |
| C6 | scaled_by_age | younger_first | A2_central | C4 |
| C7 | scaled_by_age_even | jcvi | A2_central | B1 |
| C8 | scaled_by_age_even | younger_first | A2_central | C4 |
| C9 | scaled_total_plus30 | jcvi | A2_central | B1 |
| C10 | scaled_total_plus30 | younger_first | A2_central | C4 |

All use the 2047 central population, all regions, 2,000 iterations: 42 regional jobs, registry 43 to
49. Uptake ceilings (D-002, D-003), booster eligibility (D-006) and the dose interval are unchanged.
The Shapley decomposition (D-011) and the headline do not change.

**Contrasts in 07, per draw then summarised:** A2_central - C1 (value of growing doses with
population); C5 - A2_central (further value of age-scaled supply); C5 - C7 (value of having the same
doses early); C7 - A2_central (value of the extra doses alone); C9 - A2_central (levelling off); each
of C1, A2_central, C5, C7 and C9 against B1; and younger-first against oldest-first at each supply.

### How to test

- Every existing supply x allocation combination gives an identical schedule to now.
- C5 and C7 have equal regional totals, to rounding, for doses 1+2 and for boosters.
- In the 2020 population, `scaled_by_age` x `jcvi` equals B1.
- Report doses supplied, given and unused by region. C9 and C10 may run out of willing people.
- Dev runs for all six before production, one scenario per R process.

### The figure

- **a** Extra doses against 2020-22 (%) over time, for the two supply goals.
- **b** Infections against deaths, one path per priority order in order of supply, with the 2020
  population as a reference point.
- **c** Extra deaths and admissions over B1 that remain under each supply rule, with intervals.

Short titles and direct labels; no interaction panel. The C1-C4 factorial with its interaction,
coverage by age, and peak beds go to Extended Data.

### Manuscript and response consequences

- Working message, **to be confirmed by C5-C10**: growing supply with the population is worth doing;
  going further gains much less for deaths; neither removes most of the extra deaths that come with
  ageing. If C5 shows a large gain, the message changes. Do not draft Results text before then.
- "Much less" is about deaths. On present evidence admissions still fall materially, so the text
  must name the outcome.
- R1.19 and R3.5 (partly: one alternative order, not an optimisation) are answered by panel b; R1.20
  by the new baseline, C1; R3.4 by panels b and c with the factorial in Extended Data.
- Key message 3 in `writing_notes.md` is on hold until these runs are in.

## D-012 amendment: children get the same doses under both orders; C2, C3 and C4 re-run (2026-12-22, approved)

D-012 stands except where changed here. Committed as 8215628. Production jobs for C2-C10 go to BMRC
together: 9 x 02, 63 x 03, 9 x 04+06, 9 x 05.

**1. Under-50s-first order, final definition.** Applies to C2, C3, C4, C6, C8 and C10.

- Ages 0-14 get exactly the doses, by day and dose number, that they get under oldest first with the
  same supply, region and population.
- The remaining doses go through the queue at ages 15+: groups 1-4, at-risk 16-64, 40-49, 30-39,
  15-29, 65-69, 60-64, 55-59, 50-54. Ages 15-17 stay with 18-29 because the 15-19 band cannot
  separate them.
- Label: "under-50s (ages 15-49) ahead of 50-69s; ages 5-14 vaccinated as under oldest first".

**Why.** sircovid's last priority group is everyone aged 5-29 together, so the original order also put
children ahead of 50-69s, which nobody proposed. A first fix (commit ac89a34, planning chat's
"option 2") put ages 5-14 strictly last. That was wrong: under oldest first children share the last
group with 15-29s, so it vaccinated fewer children than its comparator (10-14 first-dose coverage 0%
in C3 against 23% in A2_central) and charged the effect to the order. Holding children's doses equal
leaves the order at ages 15+ as the only difference. Option 2 was never submitted.

**2. The oldest-first queue is unchanged, and children get no realistic start date.** Both queues reach
ages 10-14 before the real rollout did (2 September 2021). Considered and rejected: a realistic start
date in every queue scenario, which would mean re-running the headline and most of the grid. No
sensitivity test was run, so we cannot say the effect is negligible, only that A2_central and B1 follow
the same rule. Disclose it.

**3. C9 and C10 are described by doses given, about +23% on 2020-22**, not the +48% supplied: 29.4M
doses go unused because everyone willing is reached. They show where extra doses stop being used, not
the most that vaccination could achieve; a faster start might still help.

**4. Panel b paths.** Oldest first: C1, A2_central, C5, C9. Under-50s first: C2, C3, C6, C10. C7 and C8 stay
off the paths because they have the same number of doses as C5 and C6. C5 - C7 (earlier doses) and
C7 - A2_central (more doses) go in the text and Extended Data. If England confirms that the gain comes
from more doses rather than earlier ones, reconsider C7 for the main figure.

**5. Scope.** C1 is the baseline for Fig. 4 only; A2_central stays the headline 2047 scenario. Panel c
shows oldest first only, against B1. The 2 x 2 figure is now SI task 0S8, to be rebuilt with the new
C2-C4.

**6. Numbers in D-012 that are superseded.** The old C2, C3 and C4 runs used the original order. Do not
quote the cost of under-50s first from them (29.8k deaths with 2020-22 doses, 5.9k with 14% more, 2.6k
in the 2020 population), nor the C1-C4 factorial and interaction, until 07 is re-run. The C1, A2_central,
A2_scaled_by_age and B1 rows are unaffected.

**7. The working message is in doubt.** Dev runs (South West, 20 draws; not to be quoted) give, for all
deaths: A2_central - C1 -2,331 (-3,103 to -1,427); C5 - A2_central -1,378 (-2,151 to -807); C7 - A2_central
-1,115 (-1,649 to -765); C5 - C7 -263 (-688 to 146). So going beyond population growth may gain more
than D-012 expected, mostly through more doses rather than earlier ones. The cost of under-50s first
falls as supply grows: 2,446 (1,656 to 3,552) with 2020-22 doses, 660 (121 to 1,145) with doses grown
with population, and nothing detectable beyond that. Set the message from the England runs.

**8. What age-scaled supply buys, in plain terms.** By 31 January 2021 first-dose coverage at 70-79 was 55%
in the real rollout; in 2047 it is 57% in C5, 27% in C7, 19% in A2_central and 4% in C1. C5 is roughly what it takes to
protect that age group as fast as in 2021.

**Checks.** The planning chat rebuilt every C1-C10 schedule in all regions from the committed code and
tested it with separate code: no errors; children's doses identical in all six pairs; A2_central, B1 and
C1 unchanged; the newest local 02 runs match the code. When the jobs run, confirm that 03 used the new
02 runs (`BMRC_guide.md`, section 10, step 6).

## D-012 amendment 2: England results settle the message; final Fig. 4 design; C9 and C10 move to the SI (2026-12-24, approved)

All nine production runs (C2-C10) are in and checked (progress_log, 2026-12-22, ninth entry). Numbers
are England, whole period, 07 run `20261222-230538-b94ef996`, mean (95% interval). They replace the dev
results in the previous amendment and the superseded numbers it lists.

**1. The message.** Growing vaccine supply is worthwhile, and a steady increase of about 20% gets most of
the benefit of the much harder early surge. But most of the extra deaths that come with ageing remain.
D-012's working message, that going beyond population growth gains "much less for deaths", is withdrawn.

Extra burden over the 2020 population (B1), oldest first:

| Supply in 2047 | Scenario | Infections | Admissions | Deaths | Share of C1's extra deaths removed |
|---|---|---|---|---|---|
| 2020-22 doses | C1 | 19.9M | 365k | 119k | - |
| +14%, steady | A2_central | 8.6M | 221k | 99k | 17% (14-20) |
| +20%, steady | C7 | 2.6M | 157k | 89k | 25% (22-29) |
| +20%, by age group | C5 | 2.5M | 152k | 86k | 28% (24-32) |
| +23% given, everyone willing reached (SI) | C9 | 0.7M | 124k | 79k | 33% (29-38) |

Paired contrasts, thousands:

| Contrast | Admissions | Deaths |
|---|---|---|
| A2_central - C1 | -143.4 (-155.7 to -131.1) | -19.6 (-22.3 to -17.1) |
| C7 - A2_central (more doses) | -64.0 (-72.1 to -55.6) | -10.3 (-12.6 to -8.0) |
| C5 - A2_central | -69.2 (-77.8 to -60.4) | -13.2 (-15.8 to -10.7) |
| C5 - C7 (same doses, earlier) | -5.1 (-12.1 to 2.1) | -2.9 (-5.2 to -0.8) |

**2. Who goes first matters most when doses are short.** Cost of ages 15-49 ahead of 50-69s, deaths: 28.1k
(23.9-32.2) with 2020-22 doses, 9.5k (6.7-12.3) at +14%, 6.2k (3.8-8.6) at +20% steady, 4.3k (1.8-6.8) at
+20% by age group, no clear difference at +23% (-1.7k, -3.7 to 0.0), and 4.9k (3.0-6.7) in the 2020
population. With 2020-22 doses it also averts 7.2M infections (6.4-8.1M).

**3. Final figure design.** Replaces the figure sections of D-012 and points 4 and 5 of the previous
amendment, except that C1 stays the baseline and A2_central the headline scenario.

- One colour per supply level in every panel, with one shared legend: 2020-22 doses #7A7A7A; +14%
  steady #7DB7E0; +20% steady #1F6FB4; +20% by age group #E08214. No colour for order or outcome.
- **A** Extra doses over time: zero line, A2_central, C7, C5.
- **B** Infections against deaths. Circles oldest first (C1, A2_central, C7, C5), triangles ages 15-49 ahead of
  50-69s (C2, C3, C8, C6). Grey lines join the steady programmes; C5 and C6 are unjoined. No 2020 point.
- **C** Extra infections, admissions and deaths over B1, oldest first: bars with 95% intervals.
- Outcome colours therefore differ from Figs 1-3, so the facet titles carry the outcome.

**4. C9 and C10 leave the main figure.** They need too much explanation there (48% more supplied, 23% given).
They stay in 07 and the registry and get an SI table. They answer "what if you simply had more
vaccine?": even with everyone willing reached, about two-thirds of the extra deaths remain.

## D-013 Fig. 5 design: robustness of the ageing effect, per person, one assumption at a time (2026-12-24, approved)

Replaces the figure design in D-008 amendment 3. Its decision that the contact-data range is a main result,
reported openly, stands. No new simulations. Numbers are England, whole period, 07 run
`20261222-230538-b94ef996`.

**Message.** An older population has more deaths and admissions per person under each alternative
assumption tested, one at a time. How much more depends mainly on contact patterns and on how old the
population becomes; the number of extra deaths depends mainly on the pathogen.

**Rows**, one per assumption, main estimate first:

| Group | Label | Scenario | Reference | Deaths per person | Admissions per person | Deaths 2020 to 2047 |
|---|---|---|---|---|---|---|
| Main estimate | As Figs 2-4 (+14% people) | A2_central | B1 | 1.44 (1.33-1.56) | 1.29 (1.24-1.35) | 155k to 255k |
| Contact patterns | 2024-25 survey, all contacts | D1_2047 | D1_2020_jcvi | 1.24 (1.16-1.32) | 1.17 (1.13-1.21) | 156k to 220k |
| | 2024-25 survey, individual contacts only | D1A_2047 | D1A_2020_jcvi | 1.38 (1.31-1.46) | 1.26 (1.22-1.30) | 173k to 272k |
| Oldest age group | Higher severity as the 80+ group ages | E1 | B1 | 1.46 (1.36-1.58) | 1.30 (1.24-1.36) | 155k to 259k |
| Pathogen | Children more susceptible | E4_2047 | E4_2020_jcvi | 1.42 (1.33-1.52) | 1.28 (1.23-1.34) | 80k to 130k |
| | Children more, adults 50+ less susceptible | E2_2047 | E2_2020_jcvi | 1.36 (1.29-1.44) | 1.22 (1.19-1.25) | 14k to 22k |
| | Influenza-like admission risk by age | E3_2047 | E3_2020_jcvi | 1.39 (1.28-1.50) | 1.20 (1.15-1.25) | 119k to 188k |
| Future population | Low migration (+6% people) | A4_low_central | B1 | 1.51 (1.41-1.63) | 1.35 (1.29-1.41) | 155k to 250k |
| | High migration (+23% people) | A4_high_central | B1 | 1.36 (1.25-1.46) | 1.24 (1.19-1.29) | 155k to 260k |
| | Older age structure (+4% people) | G1 | B1 | 1.63 (1.52-1.76) | 1.45 (1.39-1.52) | 155k to 264k |
| | Younger age structure (+26% people) | G2 | B1 | 1.27 (1.17-1.36) | 1.16 (1.11-1.21) | 155k to 247k |

**Panels.** a, deaths per person, ratio 2047 to 2020. b, admissions per person, the same. c, total deaths in
2020 and in 2047 on one line, with the difference printed.

**Why these choices.**
- Per person, because the rows have different population sizes. The caption links 1.44 per person to the
  headline 1.64 in total deaths.
- Panel c shows both years, not only the difference. A difference of 8k looks like a collapse of the
  ageing effect when it is a much smaller epidemic in both years.
- Population growth is in the labels, so the migration result can be read from the figure.
- An independent review of the mock-up prompted these last two, clearer labels, and the narrower wording
  of the message.

**Dynamic share moves to Extended Data.** It answers a different question (how much simple age
standardisation misses), and Fig. 2D covers it for the main estimate. Give it for every row, with E3U,
in an SI table.

**Considered and not run: combining the all-contacts survey with the younger age structure.** The review
suggested it. Thom's judgement: it is one very specific pairing of the two lowest rows, an outlier rather
than a plausible central case, and pairings in the other direction are equally untested. A rough
calculation, multiplying the two effects, put deaths per person near 1.09. Consequence: the paper claims
robustness to each assumption on its own, never to combinations, and says that combinations were not
tested.

**Correction to D-008 amendment 3.** Its table gives Reconnect A 78,300 excess deaths. That is the
80+ figure. The all-age figure is 99,000 (86,100-112,900), about the same as the main estimate.
Its ratios, and the Reconnect C row, are correct.

## D-008 amendment 5: production values for R and infections by age (2026-12-24, approved)

Corrects the "Mechanism" paragraph of D-008 amendment 2. Its figures came from the South West test
configuration (20 draws) and must not be quoted. England production values, whole period:

| 2047 against 2020 | POLYMOD | Reconnect C (all contacts) | Reconnect A (individual contacts) |
|---|---|---|---|
| R at the start of the epidemic | +0.4% (2.59 to 2.60) | -0.3% | -0.2% |
| Infections per person, 75-79 | 1.04 (1.01-1.07) | 0.88 (0.86-0.91) | 1.03 (1.00-1.06) |
| Infections per person, 80+ | 1.05 (1.03-1.08) | 0.84 (0.82-0.86) | 0.99 (0.97-1.02) |

R is from 07 run `20261222-121449-d8ce88fe`; infections are from 07 run `20261222-230538-b94ef996`. The
paragraph's argument stands: the reduction under Reconnect comes from who is infected, not from R.
