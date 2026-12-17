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
