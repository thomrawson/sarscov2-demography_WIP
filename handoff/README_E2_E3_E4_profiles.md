# E2, E3 and E4: sourcing the influenza profiles

Written by Claude Code, 2026-12-18, for the planning chat. Plan items: Module E (E2-E4),
phase 3. Every number used is in `handoff/E2_E4_source_data.csv` with its DOI and the table
it was read from, so it can be checked independently.

## Sources ingested

| Key | DOI | What was taken |
|---|---|---|
| Matias et al. 2016, BMC Public Health | `10.1186/s12889-016-3128-4` | Table 3: UK influenza-A-attributable hospitalisation and ONS death rates per 100,000, by age band |
| McDonald et al. 2023, Influenza Other Respir Viruses | `10.1111/irv.13146` | Table 1: Netherlands symptomatic case-fatality ratio by 5-year age band, 2011/12-2019/20 |
| Cauchemez et al. 2009, NEJM | `10.1056/NEJMoa0905498` | Relative susceptibility by age from US household transmission |
| Hayward et al. 2014, Lancet Respir Med (Flu Watch) | `10.1016/S2213-2600(14)70034-7` | Checked as a possible attack-rate deflator for E3; NOT usable, see item 2 |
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
profile against its own 2020 run. PRELIMINARY - one region, 20 draws, wide intervals.

| Profile | Ageing ratio, admissions | Ageing ratio, all deaths |
|---|---|---|
| COVID (POLYMOD) | 1.53 (1.37-1.71) | 1.68 (1.33-2.11) |
| E3 influenza severity gradient | 1.34 (1.19-1.44) | 1.71 (1.37-1.98) |
| E2 2009-like susceptibility | 1.53 (1.46-1.60) | 1.68 (1.39-2.00) |
| E4 children more susceptible | 1.62 (1.46-1.77) | 1.83 (1.45-2.36) |

Paired against the COVID ratio: E3 admissions 0.88 (0.74-1.04), Pr(below COVID) = 0.90. For deaths,
and for E2 and E4 on both outcomes, the ratios are indistinguishable from COVID at this scale.

Tentative reading, to confirm at 2,000 iterations: changing the SEVERITY gradient moves the ageing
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

## What was built (all three, 2026-12-18)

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

E3's separating result is not an artefact of the source's coarse top band. The gap is driven by
the between-band contrast - influenza's 75+/middle-age rate ratio is 16.8 against COVID's 24.8 for
80+/40-44, so influenza is simply less old-skewed - and the 75+ band holds only 3.1% of 2020
infections and 4.5% of 2047 infections, too little for the within-band split to matter. E3's
specification does not need to change.

**Item 2: the description is corrected everywhere; the deflation cannot be sourced.**
The population-burden point is accepted and is now stated in severity_profiles.R (a dedicated
"WHAT THIS CURVE IS, AND WHAT IT IS NOT" block), in both E3 rows of scenarios.csv, and in this
file. E3 is never called "influenza severity" in the code or the registry.

Flu Watch (Hayward et al. 2014, doi 10.1016/S2213-2600(14)70034-7) was fetched and read. It cannot
deflate the Matias rates, for three independent reasons: (a) it publishes age-specific infection
rates only in figure 2 and the appendix, not in a table; (b) no serological specimens were taken
below age 5; and (c) its weighting applies the 5-15 rate to the whole 0-15 population, and its
bands (0-15, 16-44, 45-64, 65+) are COARSER than Matias' at both ends. Deflating by it would make
the curve coarser, not cleaner, and would reintroduce at the young end exactly the flattening that
item 1 was testing at the old end. The scenario stands with the description corrected.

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

## What the planning chat needs to update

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
- A decision is needed only if the planning chat wants E2's reduction moved from 55+ to 65+ to
  match England's 2009 pattern more closely. Not done here.

## Still unresolved

An England-specific 2009 severity curve by age could not be obtained: both Presanis papers publish
it only as figures. This is why E2 became a susceptibility scenario rather than being built from a
figure read by eye. Flu Watch has the same problem for attack rates (item 2).
