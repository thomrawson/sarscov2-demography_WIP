## Severity override (revision plan, codebase change 9).
##
## severity_assumptions:
##   covid_fit       : no override (default)
##   covid_via_hook  : test only. All multipliers 1; must reproduce the
##                     unhooked run exactly
##   reweight_80plus : 80+ severity reweighted for its internal age mix (E1),
##                     not built yet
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


## Returns NULL (no override) or a named list of 17-long multiplier vectors
build_severity_multipliers <- function(severity_assumptions, region,
                                       population) {
  stopifnot(severity_assumptions %in% severity_assumption_options)
  rows <- c(severity_hosp_rows, severity_death_rows)

  switch(
    severity_assumptions,
    covid_fit = NULL,
    covid_via_hook = setNames(rep(list(rep(1, 17)), length(rows)), rows),
    reweight_80plus =
      stop("severity_assumptions 'reweight_80plus' is not built yet (phase 3)"),
    flu_2009 = stop("severity_assumptions 'flu_2009' is not built yet (phase 3)"),
    flu_ushape = stop("severity_assumptions 'flu_ushape' is not built yet (phase 3)"))
}
