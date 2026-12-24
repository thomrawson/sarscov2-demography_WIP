# E2, E3 and E4: sourcing the influenza profiles

Written by Claude Code, 2026-12-18, for the planning chat. Plan items: Module E (E2-E4),
phase 3. Every number used is in `handoff/E2_E4_source_data.csv` with its DOI and the table
it was read from, so it can be checked independently.

## Current state (2026-12-24): read this first

The sections below are the working record, in date order, and describe builds that have since changed.
What the code does now:

- **E2** (`flu_2009_susceptibility`): susceptibility x1.96 for ages 0-19 and x0.17 from **50+** (D-010 amendment 2).
- **E3** (`flu_ushape_deflated`): the Matias curve **divided by Flu Watch infection rates** (D-010 amendment 3).
- **E3U** (`flu_ushape`): the undeflated curve, now the reported sensitivity. "E3 as built" below means E3U.
- **E4** (`flu_susceptibility`): x1.96 for ages 0-19 only.

Production results (England, whole period, 2,000 draws; 07 run 20261222-230538-b94ef996). Ratios are total
burden in 2047 over 2020 under the same vaccine rule. The last two columns are the 2020 run against A1.

| Scenario | Admissions ratio | All deaths ratio | 2020 infections / A1 | 2020 deaths / A1 |
|---|---|---|---|---|
| COVID (A2_central) | 1.47 (1.41-1.54) | 1.64 (1.51-1.77) | - | - |
| E2 | 1.39 (1.36-1.42) | 1.55 (1.47-1.64) | 0.74 | 0.09 |
| E3 | 1.37 (1.31-1.43) | 1.58 (1.46-1.71) | 1.00 | 0.77 |
| E3U | 1.33 (1.27-1.38) | 1.57 (1.44-1.70) | 1.00 | 0.64 |
| E4 | 1.46 (1.40-1.52) | 1.62 (1.51-1.73) | 0.82 | 0.51 |

Share of 2020 admissions in the under-20s: COVID 4.5%, E3 24.8%, E3U 34.6%. At 75+: 37.5%, 27.8%, 22.6%.
E3's admissions ratio is below COVID's in 1,991 of the 2,000 draws, and E3U's in all of them.

## Sources ingested

| Key | DOI | What was taken |
|---|---|---|
| Matias et al. 2016, BMC Public Health | `10.1186/s12889-016-3128-4` | Table 3: UK influenza-attributable (A and B) hospitalisation and ONS death rates per 100,000, by age band |
| McDonald et al. 2023, Influenza Other Respir Viruses | `10.1111/irv.13146` | Table 1: Netherlands symptomatic case-fatality ratio by 5-year age band, 2011/12-2019/20 |
| Cauchemez et al. 2009, NEJM | `10.1056/NEJMoa0905498` | Relative susceptibility by age from US household transmission |
| Hayward et al. 2014, Lancet Respir Med (Flu Watch) | `10.1016/S2213-2600(14)70034-7` | Supplementary appendix Tables S4 and S5: seroconversion per 100 person-seasons by age band. The attack-rate deflator for E3 (D-010 amendment 3) |
| Presanis et al. 2011, BMJ | `10.1136/bmj.d5408` | Table 4: England 2009 pandemic infection attack rate by age; and the finding that case-severity ratios are U-shaped |

Consulted but NOT used as inputs, recorded so the search is reproducible:
- Presanis et al. 2014, Ann Appl Stat, `10.1214/14-AOAS775` (three-wave England severity). Age-specific
  severity is published only in figures; no usable table.
- Baguelin et al. 2013, PLoS Med, `10.1371/journal.pmed.1001527`. Susceptibility is estimated for only
  three broad bands (0-14, 15-64, 65+) and the posterior values are not tabulated in the paper.
- Eurostat `demo_pjangroup`, `10.2908/DEMO_PJANGROUP` (Dutch population by age), fetched to convert
  Dutch counts to rates; not needed in the end, because only the SHAPE of the curve is used.

## Findings

**1. Severity overrides do not change transmission**, so a severity curve's effect can be
predicted by reweighting the real per-draw infections: E1 moved infections by 0.009%. That is what
made the checks below cheap, and why E3 could be calibrated analytically rather than by dev runs.

**2. The published influenza admission and death curves cannot both be imposed in this model.**
Influenza mortality is MORE concentrated in the oldest ages than COVID's: relative to the admission
curve, the Dutch case-fatality curve (McDonald Table 1) is 2.75 times as skewed at 80+. Here every
death flows from a severe case, so imposing both curves at once needs a death-given-severe
multiplier of 2.75 at 80+, which puts p_G_D at 1.92 - impossible for a probability. E3 therefore
imposes the ADMISSION gradient alone and lets deaths follow it through the fitted pathway.

To state in the SI: E3 is "an influenza-like gradient in who becomes severely ill", not "influenza
severity in full". Real influenza mortality is more old-skewed than E3 represents, which would push
the ageing effect up rather than down. E3 cannot capture that, and the limitation is structural,
not a modelling choice.

**3. What the profiles do to the estimand.** Dev configuration: south_west, 20 paired draws, each
profile against its own 2020 run. SUPERSEDED by the production results at the top: one region, 20 draws,
E2 from 55+ and E3 undeflated.

| Profile | Ageing ratio, admissions | Ageing ratio, all deaths |
|---|---|---|
| COVID (POLYMOD) | 1.53 (1.37-1.71) | 1.68 (1.33-2.11) |
| E3 influenza severity gradient | 1.34 (1.19-1.44) | 1.71 (1.37-1.98) |
| E2 2009-like susceptibility | 1.53 (1.46-1.60) | 1.68 (1.39-2.00) |
| E4 children more susceptible | 1.62 (1.46-1.77) | 1.83 (1.45-2.36) |

Paired against the COVID ratio: E3 admissions 0.88 (0.74-1.04), Pr(below COVID) = 0.90. For deaths,
and for E2 and E4 on both outcomes, the ratios are indistinguishable from COVID at this scale.

Tentative reading at the time, NOT confirmed at 2,000 iterations (E2 lowers the admissions ratio about as
much as E3 does): changing the SEVERITY gradient moves the ageing
effect on admissions; changing WHO IS INFECTED (E2, E4) barely moves it. If that holds it is the
sharpest available answer to ED.1 and R3.6, because it says which pathogen characteristics the
result is sensitive to and which it is not.

CORRECTION, recorded because it was circulated earlier today: an earlier version of this note said
influenza-like severity "leaves deaths unchanged or slightly higher", from a static reweighting
giving 1.78 against COVID's 1.68. That used the published Dutch death curve, which finding 2 shows
is not implementable here. The implementable E3 gives a deaths ratio indistinguishable from COVID's
in the dev configuration. Do not quote 1.78.

**4. E2 and E3 as the plan writes them are nearly the same scenario.** The plan distinguishes E2
(2009-like, "relatively higher in children and younger adults") from E3 (U-shaped). But Presanis
et al. 2011 state the 2009 England case-severity ratios "show a clear U shape", which is E3's
shape. What marked out 2009 was who was INFECTED: the infection attack rate ran from 29.5% in
5-14-year-olds to 0.8% in the over-65s (Table 4), from pre-existing immunity in older people. That
is a susceptibility feature, not a severity feature.

## What was built (all three, 2026-12-18; E2 and E3 have changed since, see the top)

1. **E3** `severity_assumptions = "flu_ushape"`. Multiplies p_H by an age vector equal to the UK
   influenza admission shape (Matias Table 3) divided by the model's own realised 2020 admissions
   per infection (A1 run 20261216-181621-91f791be), times a constant c_hosp = 0.7631 chosen so that
   A1's total 2020 admissions are unchanged. Only ONE source, no two-country mixing: the Dutch
   death curve is not used, for the reason in finding 2. Multipliers run 0.46 (80+) to 11.55 (5-9).
2. **E2** `contact_assumptions = "flu_2009_susceptibility"`. POLYMOD rows scaled by 1.96 for ages
   0-19 and 0.17 for 55+ (Cauchemez), then renormalised so the model's 2020 R is unchanged.
3. **E4** `contact_assumptions = "flu_susceptibility"`. The same child elevation WITHOUT the over-50
   reduction, so E4 isolates "children are more susceptible" from "older people are immune".

The severity option `flu_2009` is retired; E2 is no longer a severity scenario.

Verification, 7 regions (full detail in docs/progress_log.md): 2020 R matched to the POLYMOD
baseline to 5e-8 for all three; the susceptibility ratios recovered from the built matrices are
exactly 1.96 and 0.17; E3 changes p_H_step and nothing else; no severity value hits its cap in any
of 7,000 posterior draws; and in the dev configuration E3's realised admissions-per-infection
gradient reproduces the intended multipliers (9.80 against 9.71 intended at 0-4, 0.48 against 0.46
at 80+).

## Answers to the planning chat's review of 2026-12-18

**Item 1: the flat 75+ band accounts for 9% of E3's admissions result, not most of it.**
Desk calculation, England production per-draw infections (A1 and A2_central), reweighted under
three variants. Tables: handoff/E3_flat_top_band_sizing.csv and _summary.csv.

| Variant | Admissions ageing ratio | Gap below COVID | Share of gap surviving |
|---|---|---|---|
| COVID (A2_central / A1) | 1.438 | - | - |
| E3 as built (Matias bands flat) | 1.279 | 0.159 | 100% |
| E3, 75+ un-flattened to COVID's own within-band ratio | 1.293 | 0.145 | **91%** |
| E3, EVERY band un-flattened | 1.291 | 0.147 | 92% |

E3's separating result is not an artefact of the source's coarse top band. CORRECTED REASON: an
earlier version of this section explained the 91% by saying 75+ holds few infections (3.1% in 2020,
4.5% in 2047). True, but not the explanation, since 75+ carries 37.5% of COVID's 2020 admissions and
21.9% of E3's. The driver is the between-band contrast and above all the CHILD end: E3 puts 34.9%
of 2020 admissions in the under-20s against COVID's 4.5%, and infections in the under-15s barely
grow by 2047 (0.94-0.96 at 5-14). Re-splitting the top band cannot undo a gradient whose weight has
moved to ages where the population is not ageing.

**Item 2: the description is corrected everywhere; the deflation was then an open question.**
(Settled since: E3 is deflated, D-010 amendment 3.)
The population-burden point is accepted and is now stated in severity_profiles.R (a dedicated
"WHAT THIS CURVE IS, AND WHAT IT IS NOT" block), in both E3 rows of scenarios.csv, and in this
file. E3 is never called "influenza severity" in the code or the registry.

CORRECTION (2026-12-18, later the same day). This section first said Flu Watch could not deflate the
Matias rates because it published age-specific rates only in a figure. That was written after reading
the main paper alone and is WRONG. The supplementary appendix tabulates them: Tables S4 and S5 give
seroconversion per 100 person-seasons in unvaccinated individuals, by age band, for influenza A,
influenza B and the two combined, across three pre-pandemic seasons and the pandemic waves.

The appendix's limitations are reasons to report a deflated curve as an alternative, not to dismiss
the source: no serological specimens below age 5, so 0-4 is absent where Matias has its
second-highest rate; the published weighting applies the 5-15 rate to the whole 0-15 population; and
its bands (5-15, 16-44, 45-64, 65+) are coarser than Matias' at both ends, with no split of 65-74
from 75+.

Whether to deflate is a live decision, and it matters more than un-flattening did, because the
conflation bites at the child end.

**Item 3: E2 does move toward the 2009 pattern, and overshoots.**
Realised attack rate by age, dev run, each age relative to its own run's all-ages rate, against
Presanis Table 4 under the same normalisation. Tables: handoff/E2_attack_rate_vs_2009.csv and
handoff/E2_E4_attack_rate_by_age.csv.

| Band | England 2009 | POLYMOD | E2 | E4 |
|---|---|---|---|---|
| 5-14 | 2.63 | 2.30 | 3.54 | 3.26 |
| 15-24 | 0.97 | 1.41 | 1.95 | 1.78 |
| 25-44 | 0.73 | 1.05 | 0.85 | 0.78 |
| 45-64 | 0.57 | 0.69 | 0.28 | 0.40 |
| 65+ | **0.07** | 0.38 | **0.04** | 0.22 |

E2 reproduces the qualitative signature it exists to reproduce: the over-65s go from 0.38 to 0.04
of the all-ages rate, against 2009's 0.07, and school-age children rise. But it overshoots in both
directions - children reach 3.54 against 2009's 2.63, and 45-64 falls to 0.28 against 0.57. The
cause is the band boundary: Cauchemez's reduction applies to everyone over 50, whereas England's
2009 drop was concentrated in the over-65s, with 45-64-year-olds only modestly spared. E2 is an
illustrative scenario, so this is a property to report rather than a failure, but if the planning
chat wants E2 closer to 2009 the change would be to apply 0.17 from 65+ rather than 55+. That is a
scientific choice and is not made here. Note also that the dev run is a two-year COVID epidemic,
not a single influenza season, so only the shape is comparable.

**Item 4: two of the three fixes applied; the citation is correct as it stands.**
- The "clear U shape" wording IS in Presanis et al. 2011 (BMJ, doi 10.1136/bmj.d5408), verbatim:
  "The case severity ratio estimates show a clear U shape to the age distribution (fig 3), in
  contrast to the estimated infection and symptomatic attack rates (table 4), which have an
  inverted U shape, with the peak in school age children." Checked against the full text, not from
  memory. The 2014 AOAS paper may well also characterise it that way, but it is not needed: the
  2011 paper carries the quote and is already cited for the attack rates. Recommend citing 2011.
- contacts.R comment corrected: ages 15 to 18 are 4 of the 15-19 group's 5 years, not 3. (The
  separate 3-of-5 in severity_profiles.R is correct and unchanged: Matias' band is 5-17, so only
  ages 15, 16 and 17 fall in it.)
- Renamed. ngm_eigenvalue() is now unweighted_contact_eigenvalue(), documented as the dominant
  eigenvalue of diag(population) %*% m and explicitly NOT the model's next-generation matrix; the
  stored value scale_contact_eigenvalue is now scale_unweighted_contact. Regression: D1_2047 and
  E3_2020 rebuilt, and in all 7 regions the renamed field holds an identical value and every other
  field is identical.

**Item 5: understood.** Nothing has been committed since that message.


## Follow-up corrections and the E2 boundary test (2026-12-18, later)

**The baseline population vintage is settled: ONS mid-2020, from CCG-level estimates.**
sircovid's own NEWS records it twice, at 0.11.23 ("NHS regions populations updated to ONS mid-2020
estimates") and 0.11.32 ("England NHS region populations now obtained directly from mid-2020 ONS
CCG-level estimates"), superseding a mid-2019 update at 0.10.0. We run 0.15.1, so the mid-2020
CCG-level figures apply. England total 56,550,138.

So the submitted manuscript caption is RIGHT and the code label is wrong. The registry's
`population_year = 2019` on the `rtm_baseline` rows is a misleading label, not a wrong population.

Recommendation, because this is the "fix once centrally" question: do NOT change the parameter
value. `population_year` appears in the 03 dependency query and in 21 hard-coded
`parameter:population_year == 2019` clauses across 07, 08, 09 and the figure tasks, so changing it
would stop every archived and draft run from matching - all 28 completed scenarios plus the 9 in
flight. Instead treat 2019 as an opaque registry key meaning "the fitted baseline population", say
so once in `scenarios.csv` and the Methods, and make every human-facing label read 2020. Figure code
should take the year from a single constant, not from `population_year`.

One loose end found on the way, which affects E1 rather than the figures: the model's 80+ population
(2,855,599) and the ONS mid-2020 80+ total that `00_population_projections` reads at region level
(2,804,409) differ by 1.8%. Both are mid-2020; the model aggregates CCG-level data to NHS regions
while the 80+ file aggregates the nine government office regions. E1's within-80+ reweighting uses
the latter as its 2020 reference, so the two are not on the same geography. Small, but it should be
stated rather than discovered.

**E2 boundary: SUPERSEDED by D-010 amendment 2 - the reduction now applies from 50+.**
The test below compared 55+ with a 65+ variant and recommended 65+. That recommendation was not
taken, and the 65+ variant has been removed from the code. Attack rate is susceptibility multiplied
by contacts, so England's drop at 65+ does not locate the susceptibility boundary there, and the
model already carries the contact structure; fitting the boundary to the attack rate would
hand-correct what the matrix is meant to produce. Cauchemez's own band is "older than 50", and the
pre-1957 cohorts with cross-reactive immunity were 52 or older in 2009, so the boundary is 50+,
flat 0.17, with no population weighting of the straddling 50-54 band. The 45-64 mismatch is
reported as a limitation instead. The figures below are retained as the record of the test, and
all of them are from the superseded 55+ and 65+ builds.

Built as `contact_assumptions = "flu_2009_susceptibility_65"`, a reported alternative, NOT a switch.
Dev configuration, south_west, 20 draws, each age relative to its own run's all-ages attack rate.
Table: handoff/E2_boundary_55_vs_65.csv.

| Band | England 2009 | POLYMOD | reduction from 55 | reduction from 65 |
|---|---|---|---|---|
| 5-14 | 2.63 | 2.30 | 3.54 | 3.40 |
| 15-24 | 0.97 | 1.41 | 1.95 | 1.88 |
| 25-44 | 0.73 | 1.05 | 0.85 | 0.83 |
| 45-64 | **0.57** | 0.69 | **0.28** | **0.41** |
| 65+ | 0.07 | 0.38 | 0.04 | 0.04 |
| *Total absolute error* | - | - | *2.33* | *1.97* |

The 45-64 overshoot halves, as expected. But the prediction that one change would close both
overshoots does not hold: the child figure moves only from 3.54 to 3.40 against a target of 2.63,
and 65+ does not move at all. The mechanism was right in direction and too small in size - lifting
the reduction off 55-64 raises the all-ages denominator by only 2.9% (0.419 to 0.431), nowhere near
enough to pull children down by a third. The residual child overshoot is driven by the 1.96 child
susceptibility itself, which is identical in both variants and fixed by Cauchemez. So the earlier
caveat that the boundary might not explain the child overshoot was correct.

Ageing ratios are close and all intervals overlap: admissions 1.53 (COVID), 1.53 (from 55), 1.48
(from 65); all deaths 1.68, 1.68, 1.61. The boundary is therefore a face-validity choice, not a
results-changing one, which is the easiest kind to report honestly.

Outcome: neither. The boundary moved to 50+ (D-010 amendment 2) and the 65+ option was deleted.

## What the planning chat needed to update (2026-12-18; since done or superseded)

- `docs/decisions.md`: a new decision recording (a) the E2 redefinition from severity to
  susceptibility, (b) the E2/E4 split, and (c) that E3 carries the admission gradient only, with
  the p_G_D = 1.92 impossibility as the reason. It supersedes the Module E rows of the plan.
  It should also record that review items 1 and 2 are settled: the flat 75+ band accounts for 9%
  of E3's admissions result, so E3's specification is unchanged, and no England attack rate exists
  to deflate the Matias curve, so the description is corrected instead.
- `docs/revision_plan.md` Module E table: E2's description ("2009-like: relatively higher in
  children and younger adults") does not match the England evidence and is not what was built.
- `docs/writing_notes.md`:
  - The generalisation claim should be "the result is sensitive to the severity gradient, not to
    who is infected", pending the production runs. Do not write that an influenza-like gradient
    reduces the ageing effect on deaths; the dev configuration does not support it.
  - E3 must never be called "influenza severity". The target curve is a per-100,000-POPULATION
    rate, so it embeds influenza's attack-rate gradient as well as its severity gradient. Call it
    an influenza-like age gradient in severe disease.
  - E2 overshoots 2009 in both directions (children 3.54 against 2.63, 45-64 0.28 against 0.57),
    because Cauchemez's reduction starts at 50 while England's 2009 drop was concentrated at 65+.
  - Cite Presanis et al. 2011 for the U-shape, not 2014; the quote is in the 2011 paper.
- SI: the source table above; E3's structural limitation (influenza's true mortality gradient is
  more old-skewed than E3 can represent); the 91% figure from item 1; and the E2 attack-rate
  comparison from item 3.
- SETTLED by D-010 amendment 2: E2's reduction applies from 50+, not 55+ or 65+.

## Still unresolved

An England-specific 2009 severity curve by age could not be obtained: both Presanis papers publish
it only as figures. This is why E2 became a susceptibility scenario rather than being built from a
figure read by eye.

Flu Watch does NOT have the same problem: its supplementary appendix tabulates age-specific
seroconversion rates in Tables S4 and S5 (see the correction in item 2). An earlier version of this
line said it did, and was wrong. The PDF is now in `papers/`, and the deflated curve is
in use (next section).

---

## E3 deflated by Flu Watch attack rates (2026-12-20, desk calculation, no model runs)

Answers the open question left by the D-010 amendment. Inputs: Flu Watch (Hayward et al. 2014)
supplementary appendix Tables S4 and S5, seroconversion per 100 person-seasons in UNVACCINATED
individuals, column "Influenza A and B", transcribed by Thom from the PDF now in `papers/`.

Files: `E3_deflated_multipliers.csv`, `E3_deflated_ageing_ratios.csv`, `E3_deflated_gap_vs_covid.csv`.

**Method.** Severity overrides do not change transmission, so no runs were needed: the England
per-draw infections from the production A1 and A2_central runs were reweighted by each candidate
severity curve, as the flat-75+ sizing did. The method validates - E3 as built reweighted gives an
admissions ageing ratio of 1.28 against the actual E3 runs' 1.28. Deaths are indicative only
(1.56 reweighted against 1.53 actual), because the multiplier is applied to admission probability
and deaths then follow the fitted pathway. All ratios here are A1-referenced, matching the earlier
sizing; the same-rule (B1-referenced) versions are 1.47 for COVID and 1.33 for E3.

**Deflator.** Sample-size-weighted mean over the three pre-pandemic seasons (2006/7, 2007/8,
2008/9), per 100 person-seasons: 5-15 31.70, 16-44 22.44, 45-64 19.41, 65+ 17.70. The 2009 and
2009/10 pandemic waves are excluded, because Matias' hospitalisation rates are seasonal. Adding the
post-pandemic seasonal 2010/11 season changes nothing material (28.40 / 25.10 / 17.69 / 16.66, and
74.6% of the gap surviving instead of 71.9%).

**The 0-4 gap, stated not buried.** Flu Watch took no serological specimens below age 5, and 0-4 is
where Matias has his second-highest rate, so this is the worst place for the conflation and the
place with no data. The primary assumption is that 0-4 are infected at the same rate as 5-15. Two
alternatives bracket it, 1.5x and 0.5x that rate, and the answer is insensitive: 65-90% of the gap
survives across all three.

**Band mapping.** Flu Watch's bands are coarser than Matias' at both ends. 5-15 covers model groups
5-9 and 10-14; 16-44 covers 20-24 to 40-44; 45-64 covers 45-49 to 60-64; 65+ covers 65-69 to 80+,
with no split of 65-74 from 75+. Model group 15-19 straddles two Flu Watch bands and takes
0.2 x the 5-15 rate + 0.8 x the 16-44 rate (one of its five years is age 15). Note that
`severity_profiles.R` blends the same group 3/5-2/5 for Matias, whose band is 5-17, not 5-15; the
two blends differ because the sources' bands differ, and both are correct for their own source.

**Result. Deflation shrinks E3's separating result by about a quarter and does not overturn it.**
England, whole period, 2,000 paired draws:

| Curve | admissions ageing ratio | all deaths | % of the COVID-E3 admissions gap surviving |
|---|---|---|---|
| COVID (actual runs) | 1.44 (1.37-1.50) | 1.60 (1.48-1.73) | - |
| E3 as built (actual runs) | 1.28 (1.23-1.33) | 1.53 (1.41-1.65) | 100 |
| Deflated, 0-4 = 5-15 | 1.32 (1.29-1.35) | 1.57 (1.53-1.61) | 71.9 |
| Deflated, 0-4 = 1.5x | 1.33 (1.30-1.37) | 1.57 (1.53-1.61) | 65.1 |
| Deflated, 0-4 = 0.5x | 1.30 (1.27-1.33) | 1.56 (1.52-1.61) | 89.6 |
| Deflated, + 2010/11 season | 1.32 (1.29-1.35) | 1.57 (1.53-1.61) | 74.6 |

In this desk calculation the deflated curve is below COVID's ageing ratio in every one of the 2,000 draws
for admissions, as E3 as built is. In the production runs under the same vaccine rule, it is below in 1,991.

**E3 stays a strongly child-shifted archetype after deflation.** Share of 2020 admissions in the
under-20s: COVID 4.5%, E3 as built 34.9%, deflated 25.1%. Share at 75+: 37.5%, 21.9%, 27.1%. So
deflation does not turn E3 into something that needs a different description - it is still an
influenza-like age gradient in severe disease, and the phrase "influenza severity" is still wrong
for it.

**Recommendation (Claude Code's, for the planning chat and Thom). NOT TAKEN: E3 was switched to the
deflated curve and re-run (D-010 amendment 3).** Do NOT re-run E3 with the
deflated curve, and do not switch E3 to it. Keep E3 as built as the primary, because it rests on one
published source with no imputation, and report this calculation as the tested alternative with the
numbers above. The reasons: the conclusion is unchanged in direction and in significance; deflation
buys a cleaner interpretation at the cost of three imputations (the missing 0-4 band, the coarse
65+ band, and seasons whose 65+ samples run as small as n=10); and the whole calculation costs no
runs, so it can be reported as it stands. What MUST change is the wording: the SI should say the
target curve embeds influenza's attack-rate gradient as well as its severity gradient, that
deflating by Flu Watch's England seroconversion rates was tested, and that it leaves about 72% of
the difference from COVID in place.
