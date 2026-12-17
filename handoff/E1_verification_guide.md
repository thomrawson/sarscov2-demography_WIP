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

## Step 2. What the model needs, and where each number comes from

The model has one 80+ group, and its parameters sit in a pathway: a severe case either dies in the
community (`p_G_D`) or is admitted (`1 - p_G_D`); an admitted case dies with the pathway
probability (`p_H_D`, `p_ICU_D`, `p_W_D`) or is triaged to intensive care (`p_ICU`). So the
quantities needed per band are these, not a single "severity":

| Band | Non-hospital share of deaths | Severe disease per head | `p_G_D` among severe | Hospital fatality | `p_ICU` |
|---|---|---|---|---|---|
| 80-84 | 33.0% | 1.00 | 0.110 | 25.2% | 1.00 |
| 85-89 | 40.4% | 1.52 | 0.158 | 27.7% | 0.69 |
| 90+ | 49.9% | 2.24 | 0.244 | 32.4% | 0.47 |

- **Deaths by band**: ONS deaths registered in 2020 involving COVID-19, England, ICD-10 U07.1 plus
  U07.2, via Nomis NM_161_1: 12,573 + 669 = 13,242 (80-84), 13,419 + 834 = 14,253 (85-89),
  13,903 + 1,252 = 15,155 (90+). The 2021 registrations give a similar gradient, so it is not an
  artefact of the first wave.
- **Non-hospital share**: ONS, "Deaths due to COVID-19, registered in England and Wales", reference
  table **4b** (deaths involving COVID-19 by place of occurrence and age), England columns, 2020.
  Summing the six places and taking one minus the hospital share gives 18.8% at 65-74, 28.7% at
  75-84 and 44.0% at 85+. **That table has only these broad bands**, so the three values above are
  read off a logit-linear fit through them at ages 82, 87 and 93. This is the one interpolated
  input; step 3 is what validates it.
  https://www.ons.gov.uk/peoplepopulationandcommunity/birthsdeathsandmarriages/deaths/datasets/deathsduetocovid19registeredinenglandandwales2020
- **Hospital fatality**: SAGE paper S1087 (ISARIC4C / CO-CIN, 1 August 2020 to 14 January 2021),
  Table 1, male plus female. 80-84: (904 + 587) / (3,167 + 2,749) = 25.2%; 85-89:
  (844 + 601) / (2,609 + 2,606) = 27.7%; 90+: (638 + 611) / (1,629 + 2,223) = 32.4%. These agree
  with that paper's Table 2 (female 21/23/27%, male 29/32/39%).
  https://assets.publishing.service.gov.uk/media/61e9e8bfd3bf7f0543163042/S1087_Age__sex_and_status_at_28_days_for_hospital_CO-CIN.pdf
- **Severe disease per head**: community deaths are deaths times the non-hospital share; admissions
  are the remaining deaths divided by the hospital fatality; severe = admissions + community
  deaths; divide by the step 1 populations.
- **`p_ICU`** falls with age: the fitted multiplier drops from 0.402 at 75-79 to 0.107 at 80+
  (SI "Age multipliers" table). There are no within-80+ data, so the log slope fitted over 65-69
  to 75-79 is continued. Its effect on deaths is small, because people not triaged to intensive
  care enter the general ward, where the fitted death probability is similar.

IFR is an output of the model, not an input, so no published IFR is used as an input anywhere.

## Step 3. The independent check

The derivation above never uses CO-CIN's admission **counts**, only its fatality **ratios**. So the
admissions it implies can be compared with the counts as a check:

| | 80-84 | 85-89 | 90+ |
|---|---|---|---|
| Admissions per head, implied | 1.00 | 1.44 | 1.90 |
| Admissions per head, CO-CIN observed | 1.00 | 1.45 | 1.86 |

Divide the CO-CIN admissions (5,916 / 5,215 / 3,852) by the step 1 populations to confirm the
second row. The agreement is what justifies the interpolated non-hospital shares.

A further cross-check, also not used as an input: the 90+ to 80-84 ratio in deaths per head is 3.27
in these English data, against 3.04 in Brazeau et al. (2022) Table 2 (5.71 / 8.90 / 17.36% IFR) and
3.77 from the Levin et al. (2020) metaregression, log10(IFR) = -3.27 + 0.0524 x age, evaluated at
82, 87 and 93. English data are preferred because the model's severity was fitted to English
hospital data (CHESS). **Not usable**: O Driscoll et al. (2021) and Knock et al. (2021) both treat
80+ as one group (O Driscoll, Methods: "individuals aged 80+ years considered as a single age
group"; Knock, Fig. 4 caption: "Ages 80+ were modeled as a single risk group"). They are the reason
the reweighting is needed, not a source for it.

## Step 4. Turning the bands into multipliers

Each multiplier is a weighted mean over the three bands, 2047 weights divided by 2020 weights,
**using that parameter's own denominator**: population for `p_H`, severe cases for `p_G_D`, and
admissions for the death and ICU rows. Conditional probabilities must be weighted by what they are
conditional on; weighting them by population instead is wrong and was the error in the first
version of this work.

England, `p_G_D`: with severe = (1.00, 1.52, 2.24) and `p_G_D` = (0.110, 0.158, 0.244), the
severe-weighted mean under 2047 shares (0.4811, 0.3156, 0.2033) is
(0.4811x1.00x0.110 + 0.3156x1.52x0.158 + 0.2033x2.24x0.244) / (0.4811x1.00 + 0.3156x1.52 + 0.2033x2.24)
= 0.1676; under 2020 shares (0.5112, 0.3100, 0.1788) it is 0.1635; the ratio is 1.0253.

| Parameter | England multiplier |
|---|---|
| `p_H` | 1.0240 |
| `p_G_D` | 1.0253 |
| `p_H_D`, `p_ICU_D`, `p_W_D` | 1.0078 |
| `p_ICU` | 0.9788 |

Regional values are in `E1_multipliers_proposed.csv`, and every 02 run prints the multipliers it
used, so any run's log can be checked against that file.

Because each multiplier is the 2047 mix over the 2020 mix, it is exactly 1 for the 2020 population.
B1 is therefore a valid 2020 counterpart and no separate E1_2020 run is needed (D-004 amendment).

## Step 5. What the 80+ group ends up with, and the one approximation

With this weighting the aggregate admission and death risks of the 80+ group shift by exactly the
measured amounts, **provided** the model's own fitted `p_G_D` for 80+ matches the data (0.15):

| Fitted `p_G_D` for 80+ | Admissions delivered | Deaths delivered |
|---|---|---|
| 0.15 (the data) | 1.019 | 1.036 |
| 0.16, fitted from July 2020 | 1.019 | 1.036 |
| 0.36, fitted to May 2020 | 1.009 | 1.039 |

Targets are 1.019 and 1.036. The fit puts `p_G_D` for 80+ at about 0.36 before 1 May 2020 and 0.16
from 1 July 2020, so the first wave receives somewhat less than the full admissions effect. Fixed
multipliers cannot avoid this, because the fitted probability is time-varying; the alternative
would be recomputing the multipliers per draw inside the transform, which is not worth it for a
sensitivity of this size.

## Step 6. What to expect from the run

With 80+ holding 40% of admissions, 61% of hospital deaths and 69% of all deaths in the central
2047 scenario (South West), the whole-population effect should be roughly +0.8% admissions, +1.7%
hospital deaths and +2.5% all deaths. Small, and that is the answer to R1.9: treating 80+ as one
group understates the ageing effect, but only by about this much.

## Known weaknesses

1. The hospital fatality ratios come from August 2020 to January 2021, while the deaths and places
   of occurrence cover calendar 2020. Mixing periods is a compromise; the 2021 death gradient is
   similar, which is some reassurance.
2. Registered deaths include care-home residents, who are not modelled separately
   (`carehome_beds = 0`), so their deaths sit inside `p_G_D`. This is consistent with how the model
   was fitted, but it means the community-death gradient partly reflects care-home residency rising
   with age, and assumes that relationship is unchanged in 2047.
3. Per-head gradients assume everyone aged 80+ is equally likely to be infected. If the oldest were
   infected more often (care homes in the first wave), the severity gradient is overstated.
4. `p_ICU` inside 80+ is extrapolated from the fitted slope at younger ages, not measured.
5. All bands share one gradient across regions; only the age mix differs by region.
6. The non-hospital share of deaths is interpolated from three broad ONS bands, because ONS does
   not publish place of occurrence by five-year band. The CO-CIN admissions check in step 3 is what
   supports the interpolation.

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
