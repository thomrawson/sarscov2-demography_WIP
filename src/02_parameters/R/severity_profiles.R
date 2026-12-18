## Severity override (revision plan, codebase change 9).
##
## severity_assumptions:
##   covid_fit       : no override (default)
##   covid_via_hook  : test only. All multipliers 1; must reproduce the
##                     unhooked run exactly
##   reweight_80plus : 80+ severity reweighted for its internal age mix (E1)
##   flu_ushape      : influenza-like age gradient in severe disease (E3).
##                     NOT "influenza severity": see the note at E3 below.
##
## There is no flu_2009 severity option. E2 was redefined as a susceptibility
## profile (contact_assumptions = "flu_2009_susceptibility"), because what
## distinguished 2009 in England was who was infected, not severity per case:
## Presanis et al. 2011 report that the 2009 case-severity ratios are U-shaped,
## i.e. the same shape as E3, while the infection attack rate ran from 29.5% in
## 5-14-year-olds to 0.8% in the over-65s. See handoff/README_E2_E3_E4_profiles.md.
##
## Multipliers are one 17-long vector (age groups) per severity row. They are
## applied in compute_severity() (transform.R) to the p_*_step matrices AFTER
## sircovid::lancelot_parameters_severity(). Editing support_severity.csv
## instead would not work: sircovid divides each row by its maximum, so
## scaling the 80+ entry would rescale every other age.
##
## E3 scales p_H only, by a constant c_hosp chosen so that total 2020
## admissions match A1. The death rows are NOT given their own influenza curve;
## see the structural reason recorded with the E3 data below.

severity_assumption_options <- c("covid_fit", "covid_via_hook",
                                 "reweight_80plus", "flu_ushape")

severity_hosp_rows <- "p_H"
severity_death_rows <- c("p_H_D", "p_ICU_D", "p_W_D", "p_G_D")
severity_icu_rows <- "p_ICU"


## E1: severity within the 80+ group, by five-year band. Sources and the
## arithmetic are set out in handoff/E1_verification_guide.md.
##
## The model has one 80+ group. Its parameters sit in a pathway: a severe case
## either dies in the community (p_G_D) or is admitted (1 - p_G_D), and an
## admitted case dies with the pathway probability (p_H_D etc.) or is triaged
## to intensive care (p_ICU). So the band-level quantities below are the ones
## the model actually needs, and each multiplier is a weighted mean over the
## bands using THAT parameter's own denominator: population for p_H, severe
## cases for p_G_D, admissions for the death and ICU rows. With this weighting
## the aggregate admission and death risks of the 80+ group shift by exactly
## the amount measured in the data.
##
## severity_80plus_severe   severe disease per head, relative to 80-84.
##   Severe = admissions + community deaths. Community deaths are ONS deaths
##   involving COVID-19 (England, 2020) times the share occurring outside
##   hospital; admissions are the remaining deaths divided by the hospital
##   fatality below. Cross-check: this implies admissions per head of
##   1.00/1.44/1.90, against 1.00/1.45/1.86 observed in CO-CIN. The CO-CIN
##   admission counts are not used as inputs, so that is an independent check.
## severity_80plus_p_G_D    share of severe cases dying outside hospital, from
##   the ONS place-of-occurrence table. That table has only 65-74, 75-84 and
##   85+ (33.0, 40.4 and 49.9% non-hospital at ages 82, 87 and 93), so the
##   three values are read off a logit-linear fit through those points; the
##   CO-CIN cross-check above is what validates the interpolation.
## severity_80plus_hosp_fatality  death within 28 days of admission, CO-CIN
##   (SAGE paper S1087, Table 1, both sexes): 25.2, 27.7 and 32.4%.
## severity_80plus_icu      triage to intensive care FALLS with age: the fitted
##   multiplier drops from 0.402 at 75-79 to 0.107 at 80+. There are no
##   within-80+ data, so the log slope fitted over 65-69 to 75-79 is continued.
##   Its effect on deaths is small, because people not triaged to intensive
##   care enter the general ward, where the fitted death probability is similar.
##
## Cross-check, not used as inputs: the 90+ / 80-84 ratio in deaths per head is
## 3.27 in these English data, 3.04 in Brazeau et al. (2022) and 3.77 in Levin
## et al. (2020). O Driscoll et al. (2021) and Knock et al. (2021) both treat
## 80+ as one group and so cannot inform the split.
##
## Exactness: the construction reproduces the measured shifts exactly when the
## model's own fitted p_G_D for 80+ matches the data (0.15). The fitted value
## is about 0.16 from July 2020 onwards, where the delivered shifts are
## admissions 1.019 and deaths 1.036 against targets of 1.019 and 1.036, but
## about 0.36 before May 2020, where they are 1.009 and 1.039. The first wave
## therefore gets somewhat less than the full admissions effect. Fixed
## multipliers cannot avoid this, because the fitted probability is
## time-varying.
severity_80plus_bands <- c("80-84", "85-89", "90+")
severity_80plus_severe <- c(1, 1.5166, 2.2358)
severity_80plus_p_G_D <- c(0.1103, 0.1582, 0.2444)
severity_80plus_hosp_fatality <- c(0.2520, 0.2771, 0.3242)
severity_80plus_icu <- c(1, 0.686, 0.471)


## The multipliers are the severity implied by the scenario mix within 80+
## divided by the severity implied by the 2020 mix, so they are exactly 1 for
## the 2020 population (D-004 amendment): B1 is then a valid 2020 counterpart
## and no separate E1_2020 run is needed.
severity_multipliers_80plus <- function(region, population_assumptions,
                                        population_year) {
  split <- readRDS("ONS_population_80plus.rds")
  mix <- function(scenario, year) {
    x <- split[split$scenario == scenario & split$year == year &
                 split$region == region, ]
    stopifnot(nrow(x) == length(severity_80plus_bands))
    p <- x$population[match(severity_80plus_bands, x$band)]
    stopifnot(!anyNA(p))
    p / sum(p)
  }

  mix_2020 <- mix("mid_2020", 2020)
  ## rtm_baseline is the model 2020 population; size_only keeps the 2020 age
  ## structure. Both leave the mix within 80+ unchanged, so the multiplier is 1
  mix_scenario <- if (population_assumptions %in%
                      c("rtm_baseline", "ONS_NHS_region_size_only")) {
    mix_2020
  } else {
    mix(population_assumptions, population_year)
  }

  severe <- severity_80plus_severe
  admitted <- severe * (1 - severity_80plus_p_G_D)
  ## weighted mean of a band-level quantity, using its own denominator
  ratio <- function(value, denominator) {
    f <- function(w) sum(w * denominator * value) / sum(w * denominator)
    f(mix_scenario) / f(mix_2020)
  }
  m <- list(
    p_H = sum(mix_scenario * severe) / sum(mix_2020 * severe),
    p_G_D = ratio(severity_80plus_p_G_D, severe),
    p_H_D = ratio(severity_80plus_hosp_fatality, admitted),
    p_ICU_D = ratio(severity_80plus_hosp_fatality, admitted),
    p_W_D = ratio(severity_80plus_hosp_fatality, admitted),
    p_ICU = ratio(severity_80plus_icu, admitted))

  message(sprintf("  - 80+ severity reweighted for its age mix (90+ share %s)",
                  paste(sprintf("%.1f%%", 100 * c(mix_2020[3], mix_scenario[3])),
                        collapse = " -> ")))
  for (nm in names(m)) {
    message(sprintf("      %-8s x %.4f", nm, m[[nm]]))
  }
  ## one 17-long vector per row: only the 80+ group changes
  lapply(m, function(x) c(rep(1, 16), x))
}


## E3: U-shaped influenza-like age gradient in severe disease.
##
## SOURCE. Matias et al. 2016, BMC Public Health, doi 10.1186/s12889-016-3128-4,
## Table 3, column "Hospitalisations (HES)": UK influenza-A-attributable
## respiratory hospitalisation rate per 100,000 per season, by age band:
##   0-4: 93, 5-17: 20, 18-49: 15, 50-64: 39, 65-74: 101, 75+: 252.
## The U-shape is in this row: high in infants, a trough through childhood and
## adulthood, rising steeply after 65. The model's 15-19 group straddles two
## published bands (3 of its 5 years fall in 5-17), so it is given the
## population-weighted value 3/5 x 20 + 2/5 x 15 = 18.
##
## The reference COVID curve is the model's OWN realised 2020 admissions per
## infection by age, from the A1 production run 20261216-181621-91f791be
## (England, whole period, mean over 2,000 draws). Taking it from the run
## rather than from support_severity.csv means the multiplier reshapes what the
## fitted model actually produces, including the fitted time-varying terms.
##
## The multiplier is the ratio of the two shapes, times a constant c_hosp
## chosen so that A1's total 2020 admissions are unchanged: only the age
## gradient moves, not the overall severity.
##
## WHY THE DEATH ROWS ARE NOT GIVEN THEIR OWN CURVE. Published influenza
## mortality is MORE concentrated in the oldest ages than COVID's: the Dutch
## symptomatic case-fatality ratios (McDonald et al. 2023, doi 10.1111/irv.13146,
## Table 1) imply a death curve whose 80+ value is 2.75 times as skewed,
## relative to the admission curve, as COVID's. In this model every death flows
## from a severe case, so imposing both curves at once requires a
## death-given-severe multiplier of 2.75 at 80+, which would put p_G_D at 1.92:
## impossible, as it is a probability. The two influenza curves are therefore
## not jointly representable here, and E3 imposes the admission gradient alone,
## letting deaths follow it through the fitted pathway. Consequence: E3's 2020
## deaths come out at about 62% of A1's. That is expected and does not affect
## the estimand, because only the 2047/2020 contrast within E3 is interpreted
## (revision plan, Module E), and a constant factor cancels in that ratio.
##
## WHAT THIS CURVE IS, AND WHAT IT IS NOT. The multiplier is proportional to
## flu_rate / covid_admissions_per_infection, so E3's REALISED admissions per
## infection comes out proportional to the Matias rate itself. That rate is per
## 100,000 POPULATION, i.e. attack rate x risk given infection. Influenza
## infects far more children than COVID did, so part of what E3 imposes as a
## severity gradient is really influenza's attack-rate gradient. E3 is a
## well-defined model experiment - the age gradient of severity is genuinely
## what changes in the model - but it must never be described as "influenza
## severity". Call it an influenza-like age gradient in severe disease, and
## state in the SI that the target curve embeds both ingredients.
##
## Deflating the Matias rates by an England age-specific influenza attack rate
## is an OPEN QUESTION, not a closed one. Flu Watch (Hayward et al. 2014,
## doi 10.1016/S2213-2600(14)70034-7) is the England community cohort with
## serological infection rates, and its supplementary appendix DOES tabulate
## them: Tables S4 and S5 give seroconversion per 100 person-seasons in
## unvaccinated individuals, by age band, for influenza A, influenza B and the
## two combined, over three pre-pandemic seasons and the pandemic waves.
##
## (An earlier version of this comment said the rates were published only in a
## figure. That was written after reading the main paper alone and is wrong.)
##
## The appendix's limitations are reasons to report a deflated curve as an
## alternative, not to dismiss the source: (a) no serological specimens were
## taken below age 5, so 0-4 is absent, where Matias has its second-highest
## rate; (b) the published weighting applies the 5-15 rate to the whole 0-15
## population; and (c) its bands (5-15, 16-44, 45-64, 65+) are coarser than
## Matias' at both ends, with no split of 65-74 from 75+.
##
## Whether to deflate is a decision for the planning chat, and it matters: the
## conflation bites hardest at the child end (see the next block). E3 is
## PROVISIONAL until it is settled.
##
## HOW MUCH THE COARSE TOP BAND MATTERS. Matias' top band is 75+, so 75-79 and
## 80+ receive the same rate and E3 gives them the same admissions per infection
## (0.0875) where COVID gives 0.0945 and 0.1892. Because severity overrides do
## not change transmission, this was sized exactly by reweighting the production
## per-draw infections (England, A1 and A2_central): un-flattening the 75+ band
## to restore COVID's own within-band ratio moves E3's admissions ageing ratio
## from 1.279 to 1.293, against COVID's 1.438. 91% of the COVID-E3 gap survives,
## and 92% survives when EVERY band is un-flattened. E3's separating result is
## therefore not an artefact of the source's coarse top band.
##
## WHY the flat top band matters so little is NOT that 75+ is a small group.
## (An earlier version of this comment said so, citing 75+ as 3.1% of 2020
## infections and 4.5% of 2047 infections. True, but not the explanation: 75+
## carries 37.5% of COVID's 2020 admissions and 21.9% of E3's.) The real driver
## is the between-band contrast, and above all the CHILD end: E3 puts 34.9% of
## 2020 admissions in the under-20s against COVID's 4.5%, and infections in the
## under-15s barely grow by 2047 (0.94-0.96 at 5-14). Re-splitting the top band
## cannot undo a gradient whose weight has moved to the ages where the
## population is not ageing. It is also why deflating by an attack rate would
## matter more than un-flattening did.
severity_flu_hosp_rate <- c(93, 20, 20, 18, 15, 15, 15, 15, 15, 15,
                            39, 39, 39, 101, 101, 252, 252)
severity_covid_admissions_per_infection <-
  c(0.00332479, 0.000601236, 0.00088472, 0.00182929, 0.00433375, 0.00626125,
    0.00813565, 0.00730656, 0.00761679, 0.00904181, 0.0144552, 0.0192874,
    0.0260407, 0.0332283, 0.0580376, 0.0945384, 0.189198)
## A1 admissions by age group, same run: the weights c_hosp is solved against.
severity_covid_admissions <- c(8401, 2827, 3982, 6539, 11388, 17161, 20951,
                               19976, 19349, 21634, 27420, 31625, 33312,
                               33472, 42154, 47179, 132973)

severity_multipliers_flu_ushape <- function() {
  stopifnot(length(severity_flu_hosp_rate) == 17,
            length(severity_covid_admissions_per_infection) == 17,
            length(severity_covid_admissions) == 17)
  share <- function(x) x / sum(x)
  shape <- share(severity_flu_hosp_rate) /
    share(severity_covid_admissions_per_infection)
  w <- severity_covid_admissions
  c_hosp <- sum(w) / sum(w * shape)
  m <- c_hosp * shape
  ## Overall 2020 severity is unchanged by construction; assert it.
  stopifnot(abs(sum(w * m) / sum(w) - 1) < 1e-10, all(is.finite(m)), m > 0)
  message(sprintf("  - E3 influenza-like severity gradient (population-burden curve):\n      c_hosp %.4f, multipliers %.2f to %.2f",
                  c_hosp, min(m), max(m)))
  setNames(list(m), severity_hosp_rows)
}


## Returns NULL (no override) or a named list of 17-long multiplier vectors
build_severity_multipliers <- function(severity_assumptions, region,
                                       population, population_assumptions,
                                       population_year) {
  stopifnot(severity_assumptions %in% severity_assumption_options)
  rows <- c(severity_hosp_rows, severity_death_rows)

  switch(
    severity_assumptions,
    covid_fit = NULL,
    covid_via_hook = setNames(rep(list(rep(1, 17)), length(rows)), rows),
    reweight_80plus = severity_multipliers_80plus(region, population_assumptions,
                                                  population_year),
    flu_ushape = severity_multipliers_flu_ushape())
}
