## Severity override (revision plan, codebase change 9).
##
## severity_assumptions:
##   covid_fit       : no override (default)
##   covid_via_hook  : test only. All multipliers 1; must reproduce the
##                     unhooked run exactly
##   reweight_80plus : 80+ severity reweighted for its internal age mix (E1)
##   flu_2009        : 2009-pandemic-like age curve (E2), not built yet
##   flu_ushape      : U-shaped influenza-like age curve (E3), not built yet
##
## Multipliers are one 17-long vector (age groups) per severity row. They are
## applied in compute_severity() (transform.R) to the p_*_step matrices AFTER
## sircovid::lancelot_parameters_severity(). Editing support_severity.csv
## instead would not work: sircovid divides each row by its maximum, so
## scaling the 80+ entry would rescale every other age.
##
## For E2/E3 the multipliers will include constants c_hosp and c_death,
## calibrated with dev runs so that total 2020 admissions and deaths match A1.

severity_assumption_options <- c("covid_fit", "covid_via_hook",
                                 "reweight_80plus", "flu_2009", "flu_ushape")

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
    flu_2009 = stop("severity_assumptions 'flu_2009' is not built yet (phase 3)"),
    flu_ushape = stop("severity_assumptions 'flu_ushape' is not built yet (phase 3)"))
}
