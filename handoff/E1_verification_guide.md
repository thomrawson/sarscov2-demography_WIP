# E1 (within-80+ severity): how to check every number yourself

Scenario E1 reweights the model's single 80+ severity group for the older age mix inside that
group in 2047. Every input below is a published figure or a figure derived from one by arithmetic
that is written out here. Tables: `E1_within_80plus_evidence.csv` (inputs and gradients),
`E1_multipliers_proposed.csv` (the multipliers, by region).

Papers are in `papers/`. Nothing here is taken from memory; each number has a source you can open.

## Step 1. The age mix inside 80+

| | 80-84 | 85-89 | 90+ |
|---|---|---|---|
| England, mid-2020 | 1,433,493 (51.1%) | 869,375 (31.0%) | 501,541 (17.9%) |
| England, 2047 central | 2,563,090 (48.1%) | 1,681,177 (31.6%) | 1,082,971 (20.3%) |

- **2020**: ONS mid-2020 population estimates, England, via Nomis dataset NM_2002_1
  (single years of age 80-89 plus the 90+ band). Check at
  https://www.nomisweb.co.uk/datasets/pestsyoala or by summing single years 80-84 (320,814 +
  309,975 + 292,133 + 267,663 + 242,908) and 85-89 (219,392 + 192,098 + 171,406 + 154,331 +
  132,148). Saved request:
  `NM_2002_1.data.csv?geography=TYPE480,2092957699&date=2020&gender=0&c_age=200,181...191&measures=20100`
- **2047**: the same file task 00 already reads, `popprojsicb5yrmigcat2322based.xls`, sheet
  "Persons", rows with CODE starting E4, age groups 80-84, 85-89 and 90+, column 2047, summed over
  the seven NHS regions. The total 5,327,238 equals the 80+ population in scenario A2_central, so
  it can be checked against any 02_parameters run.

**The mix barely moves**: the 90+ share rises from 17.9% to 20.3%. That is the whole of E1.

## Step 2. How severity rises with age inside 80+

Four sources. The first two are the ones used; the others are cross-checks.

| Source | 80-84 | 85-89 | 90+ | Used for |
|---|---|---|---|---|
| Hospital admissions per head, England | 1.00 | 1.45 | 1.86 | `p_H` |
| Death within 28 days of admission | 1.00 | 1.10 | 1.29 | `p_H_D`, `p_ICU_D`, `p_W_D` |
| All registered COVID deaths per head | 1.00 | 1.78 | 3.27 | the overall target |
| Brazeau et al. 2022, IFR | 1.00 | 1.56 | 3.04 | cross-check |
| Levin et al. 2020, IFR | 1.00 | 1.83 | 3.77 | cross-check |

- **Admissions and 28-day deaths**: SAGE paper S1087, "Age, sex and status at 28 days for hospital
  in patients with proven SARS-CoV-2 infection" (ISARIC4C / CO-CIN, 1 August 2020 to 14 January
  2021), Table 1. Add the male and female rows: 80-84 gives 3,167 + 2,749 = 5,916 admissions and
  904 + 587 = 1,491 deaths; 85-89 gives 2,609 + 2,606 = 5,215 and 844 + 601 = 1,445; 90+ gives
  1,629 + 2,223 = 3,852 and 638 + 611 = 1,249. Fatality is 25.2%, 27.7% and 32.4%, which agrees
  with that paper's own Table 2 (female 21/23/27%, male 29/32/39%). Divide admissions by the
  step 1 populations to get the per-head gradient.
  https://assets.publishing.service.gov.uk/media/61e9e8bfd3bf7f0543163042/S1087_Age__sex_and_status_at_28_days_for_hospital_CO-CIN.pdf
- **Registered deaths**: ONS deaths registered in 2020, England, ICD-10 U07.1 plus U07.2, via
  Nomis NM_161_1: 12,573 + 669 = 13,242 (80-84), 13,419 + 834 = 14,253 (85-89), 13,903 + 1,252 =
  15,155 (90+). Divided by the step 1 populations. The 2021 registrations give 1.00 / 1.82 / 3.61,
  so the gradient is not an artefact of the first wave.
- **Brazeau et al. 2022** (`papers/Brazeau_2022.pdf`), Table 2, "IFR (%) without seroreversion",
  page 10: 5.71, 8.90 and 17.36.
- **Levin et al. 2020**, Eur J Epidemiol: metaregression log10(IFR) = -3.27 + 0.0524 x age.
  Evaluated at ages 82, 87 and 93 this gives 10.6%, 19.4% and 40.1%. The paper's own worked
  values (4.6% at 75, 15% at 85, over 25% above 90) follow from the same equation.
- **Not usable for E1**: O'Driscoll et al. 2021 and Knock et al. 2021 both treat 80+ as one group
  (O'Driscoll, Methods: "individuals aged 80+ years considered as a single age group"; Knock,
  Fig. 4 caption: "Ages 80+ were modeled as a single risk group"). They are cited as the reason
  the reweighting is needed, not as a source for it.

English data are preferred over the meta-analyses because the model's own severity parameters were
fitted to English hospital data (CHESS), and because the two agree closely: 3.27 observed against
3.04 (Brazeau) and 3.77 (Levin) for the 90+ to 80-84 death ratio.

## Step 3. Which model parameter each gradient applies to

The model has six age-specific severity multipliers (SI Table "Age multipliers"). They do not move
together, so a single scalar would be wrong. Proposed, with direction:

| Parameter | What it is | Gradient | Direction |
|---|---|---|---|
| `p_H` | severe disease needing hospital | admissions per head | up |
| `p_G_D` | death outside hospital | derived, step 4 | up, steeply |
| `p_H_D`, `p_ICU_D`, `p_W_D` | death on each hospital pathway | 28-day fatality | up, gently |
| `p_ICU` | triage to intensive care | model's own fitted slope | **down** |

`p_ICU` falls because intensive care was given to the very old far less often: the fitted
multiplier drops from 0.402 at 75-79 to 0.107 at 80+. Continuing the slope estimated over 65-69 to
75-79 inside the 80+ group gives 1.00 / 0.69 / 0.47. This is the one gradient with no direct
within-80+ data; its effect on deaths is small, because people not admitted to intensive care
enter the general ward, where the fitted death probability is similar.

IFR is an output of the model, not an input, so no published IFR is used as a model input. The
mapping is the other way round: the pathway probabilities above combine to give an IFR, and
step 4 checks that they reproduce the observed within-80+ death gradient.

## Step 4. The one derived number

Death outside hospital cannot be read off a table at these bands, so it is solved for. Total death
risk in a band is `p_H x [p_G_D + (1 - p_G_D) x (death risk in hospital)]`. With the admissions and
hospital-fatality gradients fixed, the community-death gradient is whatever makes the total match
the observed 1.00 / 1.78 / 3.27. That gives 1.00 / 1.37 / 2.40.

It depends on the 2020 level of `p_G_D` (taken as 0.39). Varying that from 0.2 to 0.6 moves the
resulting multiplier only between 1.032 and 1.024, so the choice does not matter materially. The
direction is forced by the data: admissions x hospital fatality gives 2.39 at 90+, against 3.27
observed, so more of the oldest died without being admitted.

## Step 5. The multipliers

For each parameter, multiplier = (sum over bands of 2047 share x gradient) / (same with 2020
shares). England, `p_G_D`: numerator 0.4811 + 0.3156 x 1.372 + 0.2033 x 2.396 = 1.4012; denominator
0.5112 + 0.3100 x 1.372 + 0.1788 x 2.396 = 1.3650; ratio 1.0265.

| Parameter | England multiplier |
|---|---|
| `p_H` | 1.0182 |
| `p_G_D` | 1.0265 |
| `p_H_D`, `p_ICU_D`, `p_W_D` | 1.0070 |
| `p_ICU` | 0.9818 |

Because the multiplier is 2047 mix divided by 2020 mix, it is exactly 1 for the 2020 population.
B1 is therefore a valid 2020 counterpart and no separate E1_2020 run is needed (D-004 amendment).

Combined, the 80+ group's death risk rises by 3.6% and its admission risk by 1.8%. Note that
multiplying the four multipliers together (1.045) is not the right combination: deaths follow the
expression in step 4, not a product.

## Step 6. What to expect from the run

With 80+ holding 40% of admissions, 61% of hospital deaths and 69% of all deaths in the central
2047 scenario (South West), the whole-population effect should be about +0.7% admissions, +1.6%
hospital deaths and +2.5% all deaths. Small, and that is the answer to R1.9: treating 80+ as one
group understates the ageing effect, but only by about this much.

## Known weaknesses

1. The admissions and hospital-fatality gradients come from August 2020 to January 2021, while the
   death gradient covers calendar 2020. Mixing periods is a compromise; the 2021 death gradient is
   similar, which is some reassurance.
2. Registered deaths include care-home residents, who are not modelled separately
   (`carehome_beds = 0`), so their deaths sit inside `p_G_D`. This is consistent with how the model
   was fitted, but it means the community-death gradient partly reflects care-home residency rising
   with age, and assumes that relationship is unchanged in 2047.
3. Per-head gradients assume everyone aged 80+ is equally likely to be infected. If the oldest were
   infected more often (care homes in the first wave), the severity gradient is overstated.
4. `p_ICU` inside 80+ is extrapolated from the fitted slope at younger ages, not measured.
5. All bands share one gradient across regions; only the age mix differs by region.

## How it is implemented (added when the code was written)

- `src/00_population_projections/script.R` writes a second output,
  `ONS_population_80plus.rds`: the 80-84/85-89/90+ split by scenario, year and region, including
  the mid-2020 reference. It checks that each scenario's three bands sum to the 80+ column of the
  main output. The main output is unchanged.
- `src/00_population_projections/ONS_data_sheets/population_mid2020_80plus.csv` is the ONS mid-2020
  resource, with the Nomis query in `notes.txt`.
- `src/02_parameters/R/severity_profiles.R` holds the gradients in
  `severity_80plus_gradient`, with their sources in the comment above, and computes the
  multipliers in `severity_multipliers_80plus()`. Each 02 run prints the multipliers it used, so
  any run's log can be checked against `E1_multipliers_proposed.csv`.
- The multipliers reach the model through the existing severity hook
  (`apply_severity_multipliers()` in `transform.R`), which scales the age columns of the
  `p_*_step` matrices and caps them at 1.

Reproduce the multipliers for one region from the saved split:

```r
split <- readRDS("<00 run>/outputs/ONS_population_80plus.rds")
f <- function(sc, yr) {
  x <- split[split$scenario == sc & split$year == yr & split$region == "south_west", ]
  p <- x$population[match(c("80-84", "85-89", "90+"), x$band)]
  p / sum(p)
}
g <- c(1, 1.372, 2.396)                      # p_G_D gradient
sum(f("ONS_NHS_region_principal", 2047) * g) / sum(f("mid_2020", 2020) * g)
```

### Capping

`p_H` for the 80+ group reaches 1 in a few posterior draws during November and December 2021
(the fitted `p_H_2` runs up to 0.998), so the uplift is capped there. In the South West test this
affected a handful of quarter-day steps in 4 of 100 draws; each capped value is logged by
`apply_severity_multipliers()`. The effect is negligible, but it means E1's uplift is very
slightly smaller than the multiplier implies in the highest draws.
