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


## E1: how severity rises with age inside the 80+ group, relative to 80-84.
## Sources and arithmetic are set out in handoff/E1_verification_guide.md.
##   p_H     hospital admissions per head, England: CO-CIN/ISARIC4C (SAGE paper
##           S1087, Table 1, both sexes) over ONS mid-2020 population
##   p_*_D   death within 28 days of admission, same table (25.2, 27.7, 32.4%)
##   p_G_D   death outside hospital: the only derived gradient. Chosen so that
##           p_H x [p_G_D + (1 - p_G_D) x hospital fatality] reproduces the
##           observed gradient in all registered COVID-19 deaths per head
##           (ONS 2020, U07.1 + U07.2: 1.00 / 1.78 / 3.27). Varying the assumed
##           2020 level of p_G_D from 0.2 to 0.6 moves the multiplier only
##           between 1.032 and 1.024.
##   p_ICU   triage to intensive care FALLS with age: the fitted multiplier
##           drops from 0.402 at 75-79 to 0.107 at 80+. No within-80+ data, so
##           the log slope fitted over 65-69 to 75-79 is continued. Its effect
##           on deaths is small, because people not triaged to intensive care
##           enter the general ward, where the fitted death probability is
##           similar.
## Cross-check (not used as inputs): the 90+ / 80-84 death ratio is 3.27 in
## these English data, 3.04 in Brazeau et al. (2022) and 3.77 in Levin et al.
## (2020). O Driscoll et al. (2021) and Knock et al. (2021) both treat 80+ as
## one group and so cannot inform the split.
severity_80plus_bands <- c("80-84", "85-89", "90+")
severity_80plus_gradient <- rbind(
  p_H     = c(1, 1.453, 1.861),
  p_G_D   = c(1, 1.372, 2.396),
  p_H_D   = c(1, 1.099, 1.287),
  p_ICU_D = c(1, 1.099, 1.287),
  p_W_D   = c(1, 1.099, 1.287),
  p_ICU   = c(1, 0.686, 0.471))
colnames(severity_80plus_gradient) <- severity_80plus_bands


## The 80+ multiplier is the severity implied by the scenario population mix
## within 80+, divided by the severity implied by the 2020 mix, so it is
## exactly 1 for the 2020 population (D-004 amendment): B1 is then a valid 2020
## counterpart and no separate E1_2020 run is needed.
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

  m <- apply(severity_80plus_gradient, 1,
             function(g) sum(mix_scenario * g) / sum(mix_2020 * g))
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
