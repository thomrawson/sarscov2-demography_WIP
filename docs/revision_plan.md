# COVID 2047 – Nature Health revision plan

Dec 11, 2026 · @Thom

## Overview

The revision stays inside the calibrated England replay: 31 new model runs, no new model mechanisms, and about 6 weeks to a resubmission-ready draft at \~70% of your time, plus 2 weeks of co-author review.

**Framing.** The paper's value is a model fitted and validated against the most data-rich pandemic on record. It isolates what demographic change does to a system we understand well, rather than projecting onto a hypothetical one. Every addition tests how robust that system's conclusions are. Every request we decline would need a behavioural or pathogen model that the data cannot validate.

**Response-letter rule.** Accept anything that sharpens attribution inside the replay. Decline anything that needs an unvalidated mechanism, and say why.

Four design choices keep it parseable:

1. **Every sensitivity is a pair.** Each assumption runs on the 2020 and the 2047 population, and only the paired contrast is interpreted.
2. **Three fixed estimands.** Every scenario reports the same three numbers (Manuscript rework), so one forest plot summarises all sensitivities.
3. **Fewer iterations, paired draws.** 1,000 posterior draws × 2 stochastic runs with explicit seeds, instead of 50,000.
4. **No web app** in this revision.

**How the story changes.** Vaccine timing cannot explain most of the cumulative excess: under "scaled by age", about 75% of excess admissions and 92% of excess hospital deaths remain. Expect a static age-standardisation benchmark to account for most of the +40%/+49%. The defensible paper says ageing raises severe burden mainly through age composition; the vaccine queue under fixed capacity adds the Delta and Omicron peaks; and vaccine supply and allocation decide how much of the excess is realised. Severity- and transmission-profile sensitivities show how this depends on the age gradient of the pathogen.

## Scenarios to run

Six modules give 31 new runs. Each run is 7 regions × 2,000 iterations; the profile and contact sensitivities are 2020/2047 pairs.

### Module A — Foundations (re-runs with the new outputs)

| ID | Scenario | Populations | How in code | Runs |
| --- | --- | --- | --- | --- |
| A1 | Historic baseline, observed schedule | 2020 | `rtm_baseline` + `baseline` | 1 |
| A2 | Three existing vaccine rules | 2047 central | existing `vaccine_assumptions` | 3 |
| A3 | Central rule at intermediate horizons | 2027, 2037 | existing | 2 |
| A4 | Low/high population projections × 3 rules | 2047 low, high | existing | 6 |

Re-running is needed because the current outputs cannot give per-draw cumulative totals, age breakdowns, peaks or paired contrasts. 12 runs.

### Module B — Validation and decomposition

| ID | Scenario | Populations | How in code | Runs |
| --- | --- | --- | --- | --- |
| B1 | Queue validation: JCVI queue with historic total supply | 2020 | existing `reallocate_same_number` with `rtm_baseline` | 1 |
| B2 | Booster feasibility: count doses that rolled over because no one was yet eligible | — | post-processing of existing schedules; run a constrained version only if material | 0 |
| B3 | Size only: 2020 age structure scaled to 2047 regional totals, schedule × growth | 2047 size | new `population_assumptions = "size_only_2047"` | 1 |
| B4 | No vaccination | 2020, 2047 | existing `no_vaccines` | 2 |
| B5 | Static age-standardised benchmark | — | post-processing: A1 age-specific per-capita rates × 2047 age structure | 0 |

If B1 does not reproduce observed age-specific coverage, tune uptake and tier proportions until it does, and use the tuned queue everywhere.

**First result (dev configuration, South West).** The queue delivers 12.04M doses against 12.66M observed; the remaining 0.62M (4.9%) cannot be placed by 24 February 2022. Before running B1 for all regions, find which ages and dose numbers the shortfall falls in. If it is first and second doses, the assumed uptake is too low; if it is boosters, it is the roll-over behaviour that B2 counts.

The decomposition is a chain of paired contrasts, each with a credible interval from shared draws, reported by period (to 31 May 2021; Delta 1 Jun–30 Nov 2021; Omicron 1 Dec 2021–24 Feb 2022):

- Size = B3 − A1
- Age composition at matched coverage = A2 "scaled by age" − B3
- Vaccine supply and timing = A2 central − A2 "scaled by age"

B5 splits composition into what a static calculation predicts and the dynamic remainder; B4 shows the composition effect with no vaccination at all. 4 runs.

### Module C — Supply × allocation (2 × 2)

Supply: **S1** historic absolute supply; **S2** scaled by total population growth (current central). Allocation: **Q1** JCVI queue, oldest first; **Q2** younger adults earlier (after care homes, health workers, 70+ and clinically extremely vulnerable, vaccinate 18–49 before 50–69; generalises `vaccinate_young_earlier`).

| ID | Scenario | Populations | How in code | Runs |
| --- | --- | --- | --- | --- |
| C1 | S1 × Q1 | 2047 central | existing `reallocate_same_number` (fix its population strings) | 1 |
| C2 | S1 × Q2 | 2047 central | new allocation order in the schedule builder | 1 |
| C3 | S2 × Q2 | 2047 central | as C2 | 1 |
| C4 | S1 × Q2 | 2020 | as C2 | 1 |

S2 × Q1 is the existing central scenario. Report infections, admissions and all deaths: the better order will differ by outcome. 4 runs.

**First result (dev configuration).** With historic supply in the 2047 population the queue runs out before the end of the run: under Q1, 15–29-year-olds reach only 0–15% first-dose coverage; under Q2, 50–59-year-olds reach 27%. This is the supply constraint working as intended, not a bug, but it means S1 outcomes are driven by final coverage as much as by order. Report final coverage by age alongside every Module C result.

### Module D — Contacts

| ID | Scenario | Populations | How in code | Runs |
| --- | --- | --- | --- | --- |
| D1 | Reconnect 2024–25 matrix at its finest supported older-age bands (at least 70–74 and 75+), normalised to POLYMOD's dominant eigenvalue in 2020 | 2020, 2047 | build from [Reconnect data](https://doi.org/10.5281/zenodo.16845074) ([code](https://github.com/cmmid/reconnect_uk_social_contact_survey)); override `p$m` after `lancelot_parameters()` | 2 |

D1 is a sensitivity, not a forecast of 2047 behaviour. Compute the normalising constant once, from the next-generation matrix in the 2020 population, and apply that same constant to the 2047 matrix; renormalising 2047 separately would remove the effect of ageing on R. Report the eigenvalue ratio (what Reconnect's overall contact intensity would do to R) in text, so intensity and structure are separated without extra runs. Reconnect's published matrices use 5-year bands to 75+, and its next-generation analysis splits 75–84 and 85+: count participants per band before choosing the top split, and copy the top band to the model groups above it.

A POLYMOD rebuild with finer older bands is not feasible. POLYMOD UK has 22 participants aged 70–74 (172 contacts), 8 aged 75–79 (48 contacts) and none aged 80+, against 54–105 participants per 5-year band below 65. Pooling older participants across POLYMOD countries would mix countries with different contact patterns. The participant counts go in an SI table and answer R1.7's question directly: the 70–79 rows are sparse, and data above 80 are absent. 2 runs.

### Module E — Older-age severity and epidemiological profiles

| ID | Scenario | Populations | How in code | Runs |
| --- | --- | --- | --- | --- |
| E1 | 80+ severity reweighted for its internal age mix | 2047 central | ONS 80–84/85–89/90+ (already read in `00_population_projections`) × a published age–IFR gradient; scale the 80+ severity multipliers | 1 |
| E2 | Pandemic-influenza-like age–severity curve (2009-like: relatively higher in children and younger adults) | 2020, 2047 | replace the age multipliers for hospitalisation and death; rescale so overall 2020 severity matches the fit | 2 |
| E3 | U-shaped influenza-like curve (high in infants and the oldest) | 2020, 2047 | as E2 | 2 |
| E4 | Influenza-like susceptibility: children more susceptible | 2020, 2047 | age-specific susceptibility folded into `p$m` rows; normalise to the same 2020 R | 2 |

E2 and E3 ask: same epidemic, same overall severity, different age gradient. E4 changes who is infected. None of them reproduces 2020 data, so only the 2047/2020 contrast is interpreted. Source the curves from UK 2009-pandemic and seasonal-influenza hospitalisation-by-age estimates. 7 runs.

### Module G — Demographic composition

| ID | Scenario | Populations | How in code | Runs |
| --- | --- | --- | --- | --- |
| G1 | ONS old-age structure variant | 2047 | national variant/principal ratio by age applied to each NHS region | 1 |
| G2 | ONS young-age structure variant | 2047 | as G1 | 1 |

These bracket uncertainty in age composition, which the migration variants do not. Both are in the [2022-based NPP variants](https://www.ons.gov.uk/peoplepopulationandcommunity/populationandmigration/populationprojections/methodologies/nationalpopulationprojectionsvariantprojections2022based). 2 runs.

### Run count

| Module | New runs |
| --- | --- |
| A Foundations | 12 |
| B Validation and decomposition | 4 |
| C Supply × allocation | 4 |
| D Contacts | 2 |
| E Older-age severity and profiles | 7 |
| G Demographic composition | 2 |
| **Total** | **31** |

## Where we push back

Nine requests are declined or narrowed, each with an argument grounded in the replay's fidelity to a well-characterised system. Everything else in the decision letter is accepted in full.

| Comment | Response | Argument |
| --- | --- | --- |
| ED.1 Other pathogens and contexts | Partly | E2–E4 show how the ageing effect depends on the age–severity gradient and age-specific susceptibility, inside a validated system. A new Discussion section separates what transfers (direction, mechanism, the static benchmark) from what does not (magnitudes). Claims are restricted to COVID-like respiratory pandemics. |
| R3.2, R1.25 Adaptive or alternative NPI timing | Decline runs | The fitted transmission rate blends policy, behaviour and season, so re-timing "the policy" needs a behavioural model the data cannot validate. The extra burden accrues July 2021–February 2022, after Step 4, when the only measure was Plan B; lockdown dates cannot produce those peaks. Evidence: the by-period decomposition and a table of hospital occupancy per 100,000 at each historical intervention date, 2020 vs 2047. The estimand is stated as the demographic effect under the historical policy calendar. |
| R3.5 Re-optimise prioritisation | Partly | One alternative order under fixed supply (Module C). A full optimisation is a different paper; discuss Bubar et al. (2021) and Atienza-Diez et al. (2024). |
| R1.10 VE by age; infection vs severe protection | Decline runs | Move the VE assumptions into the main Methods. VE values come from English effectiveness studies of the same products and period, so they belong to the characterised system. The decomposition and the no-vaccine pair carry the mechanism test. |
| R1.8 Declining older-age contacts; carers | Partly | D1 uses Reconnect's measured older-age contacts (separate 70–74 and 75+ bands) rather than assumed declines. Carer contacts are not identifiable in POLYMOD or Reconnect; state as a limitation. |
| R1.6 Contact projection method | Text only | Give the equations and state which properties are preserved (Arregui Method 1); discuss density correction as the alternative. |
| R3.3 Synthetic projected matrices | Decline | Reconnect is a measured contemporary alternative, stronger evidence than a synthetic projection. Finer older bands cannot come from POLYMOD: its UK sample has 22 participants aged 70–74, 8 aged 75–79 and none aged 80+. D1 resolves 70–74 and 75+ from Reconnect; E1 handles severity within 80+. |
| R1.22 Capacity feedback | Text only | Report peaks against the historical peak and state that mortality is conditional on no capacity constraint. |
| R1.11 Natural immunity sensitivity | Text only | The code uses 3 years; fix Table S14. The fit is conditioned on this value, so varying it would break the validation. |

**Concede one point ourselves.** The after-Step-4 argument is strong for lockdown starts but weaker for easing steps: a government watching 2047-level Delta admissions would probably have delayed Step 4. Say so in the Discussion before Referee 3 does.

## Codebase changes before the new runs

Nine changes come first, on the `revision` branch of the WIP repo; port to the polished repo at the end. None of them modifies sircovid, spimalot or dust: every hook is in the parameter list built by `transform.R` or in `03_simulations`.

1. **Scenario arguments and registry.** Add `contact_assumptions` and `severity_assumptions` alongside the existing arguments, and split vaccine supply from allocation. Keep one `scenarios.csv` (scenario ID + every argument) that the SLURM array reads. Every new argument goes into the 02 and 03 `orderly.yml` parameters **and** the `latest(parameter:... == ...)` dependency query in 03.
2. **Schedule builder.** Fold the vaccine branches of `create_baseline()` into one `build_schedule(supply, allocation, population)` and add the younger-adults-earlier order (Q2). The three existing rules must produce identical schedules after the refactor.
3. **Explicit seeds.** Pass a seed per iteration and epoch to `sircovid::lancelot$new()`. dust currently seeds from R's random number generator, so scenarios share random numbers only by accident.
4. **Iterations.** 2,000 (1,000 draws × 2). Check once: A1 and the central scenario at 2,000 vs the existing 50,000; accept if means differ by under 1% and interval edges by under 2%.
5. **Per-draw summaries in `03_simulations`.** Per iteration: posterior row, region, cumulative infections, admissions, hospital deaths, community deaths, total deaths, peak general and ICU occupancy and dates, by age group and by period. Source states: `D_hosp`, `D_non_hosp`, `cum_admit_by_age`, `cum_infections_disag` (confirm with `names(info$index)`).
6. **Contrasts task `07_contrasts`.** Sum regions within draw, join each scenario to its reference on (iteration, region), compute differences, % changes, per-100,000 rates and ratios, and summarise as mean, median, 95% interval and Pr(difference > 0). Output one tidy `scenario_summaries.csv`.
7. **Cumulative intervals.** Compute cumulative totals within each draw before taking quantiles.
8. **Contact override hook.** In `stage_parameters()`, if the baseline carries a contact matrix, replace `p$m` (19 × 19, built as sircovid builds it: the care-worker row and column hold the mean of the worker-age columns) and normalise it to the reference dominant eigenvalue. Used by D1 and E4.
9. **Severity override hook.** Replace the age multipliers for hospitalisation and death in the severity inputs, with a rescaling step that matches overall 2020 severity. Used by E1–E3.

The Rt difference trajectory (paired, with interval) comes out of change 5 and replaces "overlapping intervals" language.

## Email to the editor

Send this in week 1, before any production runs. The editor called generalisation "essential", so this email is the main risk check on the lean plan. Confirm the handling editor's name and the current deadline on the decision letter first; Dr Righetto handled the presubmission enquiry.

**Subject:** Manuscript \[ID\] – proposed revision plan and two questions

Dear Dr Righetto,

Thank you for the constructive decision on our manuscript, "The impact of an ageing population on pandemic risk in England". Before we commit computing time, we would value your view on our plan, particularly on generalisation.

The central strength of the study is that it uses a model fitted to the most detailed age-stratified pandemic data available, so the effect of demographic change can be isolated in a well-characterised system. We propose to deepen that strength rather than replace it with a stylised model whose assumptions the data cannot test. Specifically, we will:

1. validate our vaccine allocation algorithm against the observed 2021 roll-out, as both referees requested;
2. formally decompose the excess burden into population size, age composition and vaccine supply and timing, by epidemic period, with credible intervals from paired posterior draws, against a static age-standardisation benchmark;
3. vary vaccine supply and prioritisation separately in a factorial comparison;
4. test the conclusions under contemporary contact patterns (Reconnect 2024–25, with separate 70–74 and 75+ bands), reweighted severity within the 80+ group, and ONS old- and young-age-structure projections;
5. address generalisation by re-running the analysis with influenza-like age–severity curves and age-specific susceptibility, so that the dependence of our conclusions on pathogen characteristics is shown explicitly, and restrict our claims to respiratory pandemics accordingly; and
6. report per-capita, age-specific and all-setting mortality outcomes and peak hospital and ICU occupancy, with substantially revised framing.

We do not plan to add adaptive intervention triggers: the model's fitted transmission rates combine policy, behaviour and seasonality, so re-timing interventions would require a behavioural model that cannot be validated. We will instead show that most of the excess accrues after July 2021, when no lockdowns were in place, and quantify hospital pressure at each historical intervention date.

We have two questions:

1. Would this approach to generalisation meet your expectations for the journal?
2. The report we received contains no comments under Referee 2. Could you confirm whether Referee 2 provided comments to the authors?

With thanks and best wishes,

Thomas Rawson, on behalf of the authors

## Manuscript rework

The revised paper asks how an older population changes the burden of a COVID-like pandemic in a well-characterised system, and what drives that change. Five display items carry it, all built on three fixed estimands.

### Estimands (define in Methods, report for every scenario)

1. **Ageing ratio.** Outcome in the 2047 population divided by the 2020 population under identical assumptions, in total and per capita. Outcomes: admissions, all COVID-19 deaths (hospital + community), hospital deaths, peak general and ICU occupancy.
2. **Dynamic share.** The part of the 2047 excess not predicted by static age-standardisation (B5).
3. **Vaccine supply and allocation effect.** Deaths and admissions under each Module C cell minus the central scenario.

### Figures

Working title: "Population ageing and the burden of a COVID-19-like pandemic in England: a modelling study".

| Display item | Message | Scenarios |
| --- | --- | --- |
| Fig. 1 | Study design and demographic change (current Fig. 1, plus the decomposition chain) | — |
| Fig. 2 | Ageing raises severe burden far beyond population growth: totals, per capita, by age, all-setting deaths, peaks, against the static benchmark | A1–A3, B5 |
| Fig. 3 | What drives the excess: size, composition and vaccine supply/timing, by period | B3, B4, A2 |
| Fig. 4 | Supply versus allocation in the 2020 and 2047 populations | C, A2 |
| Fig. 5 | Robustness: ageing ratio and dynamic share across contacts, older-age severity, influenza-like profiles and demographic variants | D, E, G, A4 |
| Extended Data | Queue validation; current Figs 2–3 (time series and mechanism); contact matrices; profile curves; occupancy at historical intervention dates; migration grid | B1, A |

### Section changes

- **Abstract.** Lead with the ageing ratio for all deaths and admissions, total and per capita, as conditional simulation intervals. Name hospital deaths where used. Replace "largely attributed to the changes in order of vaccination" with the decomposition result. Define vaccine rules in plain words.
- **Introduction.** State the contribution relative to Williams & Manfredi, Geard, McDonald and Møgelmose: a calibrated replay plus a decomposition of mechanisms. Make the "well-characterised system" rationale explicit.
- **Results.** Four sections following Figs 2–5. Every headline number gets a paired interval. Drop "can only be explained by" and "not significantly different".
- **Discussion.** What transfers to other pathogens and what does not, using E2–E4. The policy-calendar estimand and the Step 4 concession. Bubar, Atienza-Diez, Moore and Sonabend. Remove the "highest-value" claim; qualify care-home growth and migration statements as conditional on vaccine supply; call the migration scenarios low-, central- and high-population projections.
- **Limitations.** Clinical-risk and occupational groups change only scheduling; no capacity feedback; care homes not modelled separately; carer contacts not represented; intervals exclude structural uncertainty.
- **Methods.** Contact projection equations and preserved properties; 70+ handling; vaccine algorithm with dose sharing and booster roll-over; VE assumptions; 1,000 draws × 2 stochastic runs; fixed assumptions outside the intervals; profile construction.
- **SI.** Fix every row under Errors found; add sections for validation, decomposition, factorial, contacts, older-age severity, profiles and demographic variants.

## To-do list

Six phases; phase 3 overlaps phase 2 once the pipeline is done. Each task has one line of guidance.

### Phase 0 — Set-up (week 1)

- [ ] Finish Claude Code set-up: `revision` branch, `CLAUDE.md`, `docs/revision_plan.md` Follow the setup guide; check Claude Code can list Module B's scenario IDs.
- [ ] Record the orderly IDs behind the submitted figures Needed to reproduce submitted numbers if a referee asks.
- [ ] Send the editor email Start the pipeline work meanwhile, but run nothing at production scale until the editor replies.
- [ ] Share the lean plan with Melinda and the Imperial co-authors
- [ ] Set up the response-to-referees document with the tracker IDs

### Phase 1 — Pipeline (weeks 1–2)

- [ ] Scenario arguments, registry and `build_schedule()` (codebase changes 1–2) Regression check: the three existing vaccine rules give identical schedules.
- [ ] Explicit seeds (change 3) Test: the same scenario run twice gives identical output.
- [ ] Per-draw summaries, `07_contrasts`, cumulative intervals (changes 5–7)
- [ ] Contact and severity override hooks (changes 8–9) Test: with the default matrix and multipliers passed through the hooks, outputs match the unhooked run.
- [ ] Monte Carlo check, 2,000 vs 50,000 iterations (change 4)
- [ ] Fix the code issues under Errors found (rows 6, 7, 8)

### Phase 2 — Core results (weeks 2–3)

- [ ] Run Module A
- [ ] Run B1 and compare queue coverage with observed coverage by age and week If it misses, tune uptake and tier proportions and report before/after in the SI.
- [ ] B2: count booster doses that rolled over in the existing schedules
- [ ] Run B3, B4; compute B5
- [ ] Run Module C
- [ ] Produce the decomposition by period and the age-specific differences
- [ ] Build the occupancy-at-intervention-dates table (2020 vs 2047)
- [ ] Checkpoint: draft Results for Figs 2–4 and confirm the storyline

### Phase 3 — Sensitivities (weeks 3–4)

- [ ] Source the influenza age–severity curves and susceptibility profile UK 2009-pandemic and seasonal hospitalisation-by-age estimates; document each conversion to model multipliers.
- [ ] Build the Reconnect matrix (D1) and tabulate participants and contacts per age band for POLYMOD UK and Reconnect Save each matrix as an SI figure; report the eigenvalue ratio for Reconnect.
- [ ] Choose the age–IFR gradient for E1 and build the 80+ reweighting
- [ ] Download the ONS old- and young-age-structure variants (G1–G2)
- [ ] Run Modules D, E and G
- [ ] Draw the robustness forest plot (Fig. 5)

### Phase 4 — Writing (weeks 5–6)

- [ ] Make Figs 1–5 and Extended Data
- [ ] Rewrite in this order: Results, Methods, Introduction, Discussion, Abstract
- [ ] Update the SI and fix every row under Errors found
- [ ] Add the new references; cite the original Perez-Guzman et al. article

### Phase 5 — Response to referees (weeks 5–6)

- [ ] Answer every tracked comment Pattern: thanks, what was done (or why not), the key number, and where it is.

### Phase 6 — Review and resubmission (weeks 7–8)

- [ ] Circulate to co-authors with two weeks for comments
- [ ] Port the code to the polished repository and mint a Zenodo DOI
- [ ] Resubmit

## Reviewer comment tracker

Of 38 points, 29 are accepted, 6 partly met and 3 declined as new runs, each with an argument (see Where we push back). The Referee 2 section is empty.

| ID | Point | Response | Plan items |
| --- | --- | --- | --- |
| ED.1 | Go beyond England and COVID-19: other pathogens, contexts, response behaviour | Partly | E2–E4, Discussion, email |
| R1.1 | Distinguish contribution from prior literature; show the vaccine mechanism directly; inform the response | Accept | B, C, Introduction |
| R1.2 | Queue reproduces baseline vaccination with scaling = 1 | Accept | B1 |
| R1.3 | Dose 1/2 supply sharing; booster eligibility and interval | Accept | B2, Methods, Errors 4 and 14 |
| R1.4 | Clinical-risk and occupational groups: risk or only scheduling? | Accept (text) | Limitations |
| R1.5 | Contemporary matrix (Reconnect); intensity vs structure | Accept | D1, eigenvalue ratio |
| R1.6 | Projection equations; Arregui | Partly (text) | Methods |
| R1.7 | How the 70+ category was split | Accept | D1, POLYMOD counts table, Errors 15 |
| R1.8 | Declining older-age contacts; carers | Partly | D1, Limitations |
| R1.9 | Age mix within 80+ | Accept | E1 |
| R1.10 | VE by age; infection vs severe protection | Decline runs | Methods, B4, decomposition |
| R1.11 | Natural immunity 3 vs 6 years | Accept (text) | Errors 1 |
| R1.12 | NGM durations across variants | Accept (text) | Errors 9 |
| R1.13 | Allocation scope; Table S3 | Accept (text) | Errors 2, 3 |
| R1.14 | Per-capita and age-specific outcomes | Accept | Code 5–6 |
| R1.15 | Mortality in hospital and community | Accept | Code 5, estimands |
| R1.16 | Paired intervals; overlap language; 1,000 vs 50,000; fixed assumptions | Accept | Code 3–7, Methods |
| R1.17 | Migration range vs other uncertainty | Accept | G1–G2, Fig. 5 |
| R1.18 | Decompose size, composition, vaccine timing; peaks vs cumulative; by age | Accept | B3–B5, decomposition |
| R1.19 | Fixed supply, varying allocation; Bubar | Accept | C1–C4, Discussion |
| R1.20 | Historic supply reallocated to priority groups | Accept | C1 |
| R1.21 | Migration conclusion conditional on supply | Accept (text) | Results, Discussion |
| R1.22 | Peak occupancy; capacity feedback | Partly | Code 5, text |
| R1.23 | Care-home growth claim | Accept (text) | Discussion |
| R1.24 | "Highest-value" claim | Accept (text) | Discussion |
| R1.25 | Vaccination combined with NPI timing/intensity | Decline runs | Occupancy table, Discussion |
| R1.26 | Five references; original Perez-Guzman | Accept | References |
| R1.27 | Abstract endpoint, conditional framing, attribution | Accept | Abstract |
| R1.28 | Controlled comparison vs recommendations | Accept (text) | Introduction, Discussion |
| R1.29 | Start date; Fig. 3D label | Accept | Errors 10, 11 |
| R3.1 | Mechanism vs cumulative excess; decomposition; benchmark | Accept | B3–B5, Abstract |
| R3.2 | Fixed intervention dates; adaptive triggers | Decline runs | Occupancy table, by-period decomposition, Step 4 concession |
| R3.3 | 80+ resolution; old and synthetic contacts | Partly | E1, D1 |
| R3.4 | Supply vs allocation factorial; queue validation | Accept | C, B1 |
| R3.5 | Reassess prioritisation | Partly | C2–C4, Discussion |
| R3.6 | Conditional intervals; overlap; restrict claims or archetypes | Accept | Methods, E2–E4, framing |
| R3.m1 | Plain-language vaccine definitions | Accept (text) | Results, Methods |
| R3.m2 | Population projections, not migration | Accept (text) | Throughout |
| R2 | No comments in the report | Ask editor | Email |

## Timeline and effort

The plan is about 4.75 person-weeks of your time: 6 calendar weeks at \~70% to a resubmission-ready draft, then 2 weeks of co-author review. Starting the week of 14 December and allowing two weeks over Christmas, resubmission lands around late February 2027.

*Chart: Results frozen by week 4, resubmission at week 8 (revision timeline · 10 phases, 4 milestones)*

The storyline checkpoint at week 3 matters most: the decomposition decides the abstract, so confirm it before the sensitivities and writing start.

| Phase | Your effort (person-weeks) | Runs |
| --- | --- | --- |
| 0 Set-up and editor email | 0.25 | none |
| 1 Pipeline changes | 1 | test runs only |
| 2 Core results | 0.75 | 20 |
| 3 Sensitivities | 1 | 11 |
| 4 Writing | 1 | none |
| 5 Response letter | 0.5 | none |
| 6 Review and resubmit | 0.25, plus \~2 weeks waiting | none |
| **Total** | **\~4.75** | **31** |

Three risks:

1. **The editor rejects the generalisation approach.** The fallback is a small stylised single-wave layer with three pathogen archetypes, adding about two weeks. Hold production runs until the editor replies.
2. **Referee 3 holds firm on fixed intervention dates.** The occupancy table, by-period decomposition and the Step 4 concession are the defence; a fixed one-week earlier/later shift of lockdown dates is the cheapest extra if needed.
3. **Influenza profile curves take longer to source.** Budget 2–3 days; if UK estimates are thin, use one well-documented curve per profile and say so.

## Errors found in the code and SI

Reading the WIP code against the SI and the sircovid 0.15.1 source turned up 16 issues. Rows 4, 6, 9, 14 and 15 are confirmed from the package source; in rows 4 and 9 the code is right and only the SI text is wrong. Most fixes are one line of text, and several answer referee points outright.

| # | Where | Issue | Fix |
| --- | --- | --- | --- |
| 1 | SI Table S14 vs `baseline.R` | Code sets natural immunity to 3 years (`1 / (3 * 365)`); Table S14 says 6 years | Correct Table S14 to 3 years; answers R1.11 |
| 2 | SI §3.4 vs `baseline.R` | SI says the queue is used for "our other two" scenarios; `baseline_scaled_up` scales by age with no reallocation | State that only "scaled and reallocated" uses the queue; answers R1.13 |
| 3 | SI Table S3, row V1 | Says a 3-week delay, then "mean waning time of 24 weeks"; code uses 21 days | Delete the 24-week clause |
| 4 | `baseline.R` + `vaccine_schedule_future()` | Confirmed: second doses are given 77 days (11 weeks) after first doses; with the 7-day delay to effect, full second-dose protection starts at 12 weeks. Code is right | SI: state an 11-week dose interval plus a 7-day delay to protection |
| 5 | Main Methods vs `03_simulations` | "50,000 draws from the posterior" is 1,000 posterior samples cycled 50 times with new stochastic runs | Describe accurately; answers part of R1.16 |
| 6 | `03_simulations` + dust | Confirmed: with `seed = NULL`, dust seeds from R's random number generator, so `set.seed(42L)` already gives scenarios common random numbers by accident. Any new random draw (e.g. in the controller) silently breaks the pairing | Explicit seed per iteration and epoch (codebase change 3) |
| 7 | `baseline.R`, `reallocate_same_number` branch | Checks for `ONS_NHS_region_low`/`_high` instead of `..._low_migration`/`..._high_migration`, so it would stop for those projections | Fix strings, or retire the branch into `build_schedule()` |
| 8 | Code vs SI Table S14 | Cross-immunity Wildtype→Alpha is 0.96 in code, 0.95 in SI | Make them agree |
| 9 | SI §4.6 vs §2.2 | Confirmed: `lancelot_Rt()` uses the variant-specific `rel_gamma` durations. Code is right; the SI sentence saying durations are equal across variants is wrong | Correct SI §4.6; answers R1.12 |
| 10 | Code labels vs manuscript | Baseline run is labelled 2019 in code and Fig. 3D; manuscript says ONS mid-2020 | Confirm the vintage of `sircovid_population()` and label consistently; answers R1.29 |
| 11 | Results vs Methods | Simulation period starts 1 January 2020 in Results, 16 March 2020 in Methods | Say outcomes are counted from the fitted regional start date (prior from 1 January) and use one date |
| 12 | SI JCVI table vs model | Tier 1 (care-home residents and staff) is empty because care-home groups are set to zero (`carehome_beds = 0`, `c(population_SET, 0, 0)`) | Say so in Methods and Limitations; relevant to R1.4 and R1.23 |
| 13 | SI §5.4 | Refers to "Figure 5B" for Rt; Rt is Fig. 3B | Fix cross-reference |
| 14 | `vaccine_schedule_future()` | Confirmed: boosters are allocated with no link to second-dose timing (interval set to infinity), and the default `booster_proportion` makes all 19 groups eligible. Doses the model cannot give roll over (`vaccine_catchup_fraction = 1`), so they are delayed, not lost | Describe in Methods; B2 measures the delay; answers R1.3 |
| 15 | `sircovid_transmission_matrix()` | Confirmed: POLYMOD is reweighted for reciprocity with a single 70+ bin (age limits stop at 70), then the per-capita transmission rate is copied to 70–74, 75–79 and 80+. Each group's per-person contacts are identical and the 70+ total is preserved; copying happens after reciprocity. POLYMOD does contain participants over 70, so 70–79 is aggregation of sparse data (30 UK participants), while above 80 the data are absent | State in Methods and the Fig. 5 caption; POLYMOD UK has 22 participants aged 70–74, 8 aged 75–79 and none 80+, so finer POLYMOD bins are not estimable; D1 uses Reconnect's bands; answers R1.7 |
| 16 | `sircovid_transmission_matrix()` cache | Confirmed: cached by region name only, ignoring population. HPC results are safe (fresh R process per SLURM job); running scenarios one after another in one session, as the `run.R` loops do, silently reuses the first matrix | One scenario per process; the `p$m` override bypasses the cache; check saved `contact_matrix.rds` differ between scenarios |
