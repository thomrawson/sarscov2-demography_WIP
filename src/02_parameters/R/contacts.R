## Contact-matrix override (revision plan, codebase change 8).
##
## contact_assumptions:
##   polymod            : no override; sircovid builds p$m itself (default)
##   polymod_via_hook   : test only. Default POLYMOD sent through the hook;
##                        must reproduce the unhooked run exactly
##   reconnect          : Reconnect 2024-25 (D1), not built yet. Use the finest
##                        older bands its participant counts support (at least
##                        70-74 and 75+) and copy the top band to the model
##                        groups above it
##   flu_susceptibility : POLYMOD with age-specific susceptibility on the
##                        rows (E4), not built yet
##
## The override is a full 19 x 19 matrix, stored in the baseline and copied
## into p$m by stage_parameters() in transform.R. It is scaled by one factor,
## computed on the 2020 population, so that its next-generation dominant
## eigenvalue matches default POLYMOD in 2020. The same factor is used for
## every population, so ageing can still change R.
##
## There is no finer POLYMOD option (D2 was dropped): POLYMOD UK has 22
## participants aged 70-74, 8 aged 75-79 and none aged 80+.

contact_assumption_options <- c("polymod", "polymod_via_hook", "reconnect",
                                "flu_susceptibility")


## Per-capita transmission matrix (17 x 17), built exactly as
## sircovid:::sircovid_transmission_matrix() does but without its cache
## (which is keyed by region only): age limits up to 70, then the 70+ row and
## column are copied to 70-74, 75-79 and 80+.
polymod_transmission_matrix <- function(population) {
  max_age <- 70
  age_bins <- sircovid:::sircovid_age_bins()
  survey_pop <- data.frame(lower.age.limit = age_bins$start,
                           population = population)
  contact <- suppressMessages(socialmixr::contact_matrix(
    survey.pop = survey_pop, socialmixr::polymod,
    countries = "United Kingdom",
    age.limits = age_bins$start[age_bins$start <= max_age],
    symmetric = TRUE))
  transmission <- contact$matrix /
    rep(contact$demography$population, each = ncol(contact$matrix))
  extra <- age_bins$start[age_bins$start > max_age]
  i <- c(seq_len(nrow(transmission)), rep(nrow(transmission), length(extra)))
  transmission <- transmission[i, i]
  nms <- sprintf("[%d,%d)", age_bins$start, age_bins$end)
  dimnames(transmission) <- list(nms, nms)
  transmission
}


## Add care-home rows and columns as sircovid:::lancelot_transmission_matrix()
## does with eps = 0, m_CHW = 0, m_CHR = 0 (our settings in transform.R).
## CHW gets the mean of the worker-age columns; CHR is all zero.
add_carehome_contacts <- function(m, eps = 0, m_CHW = 0, m_CHR = 0) {
  index_workers <- sircovid:::lancelot_index_workers()
  n_age_groups <- nrow(m)
  m_gen_chw <- apply(m[seq_len(n_age_groups), index_workers], 1, mean)
  m_gen_chr <- eps * m[n_age_groups, seq_len(n_age_groups)]
  i <- seq_len(n_age_groups)
  i_chw <- n_age_groups + 1L
  i_chr <- n_age_groups + 2L
  ret <- matrix(0, n_age_groups + 2, n_age_groups + 2)
  ret[i, i] <- m
  ret[i, i_chw] <- ret[i_chw, i] <- m_gen_chw
  ret[i, i_chr] <- ret[i_chr, i] <- m_gen_chr
  ret[i_chw:i_chr, i_chw:i_chr] <- c(m_CHW, m_CHW, m_CHW, m_CHR)
  nms <- c(rownames(m), "CHW", "CHR")
  dimnames(ret) <- list(nms, nms)
  ret
}


## Dominant eigenvalue of the next-generation structure N_i * m_ij
ngm_eigenvalue <- function(m, population) {
  max(Mod(eigen(population * m, only.values = TRUE)$values))
}


## Returns list(matrix = 19 x 19 matrix or NULL, scale = eigenvalue factor)
build_contact_matrix <- function(contact_assumptions, region, population) {
  stopifnot(contact_assumptions %in% contact_assumption_options)
  if (contact_assumptions == "polymod") {
    return(list(matrix = NULL, scale = 1))
  }

  make_matrix <- switch(
    contact_assumptions,
    polymod_via_hook = function(pop) polymod_transmission_matrix(pop),
    reconnect = stop("contact_assumptions 'reconnect' is not built yet (phase 3)"),
    flu_susceptibility =
      stop("contact_assumptions 'flu_susceptibility' is not built yet (phase 3)"))

  ## Both the matrix and the normalising factor are built on the 2020
  ## population and then used unchanged for every population. This matches
  ## what sircovid does in an unhooked run: sircovid_transmission_matrix()
  ## is keyed by region and always built from sircovid_population(region), so
  ## the projected scenarios hold the per-capita contact rates fixed and let
  ## the population change (the projection method stated in the Methods).
  ## Rebuilding the matrix on the scenario population instead would change
  ## socialmixr's reciprocity correction (up to 35% element-wise here, and
  ## -6% on the 2047 dominant eigenvalue), so the override would carry a
  ## second mechanism and would no longer reproduce the unhooked run.
  population_ref <- sircovid:::sircovid_population(region)
  m_polymod_ref <- polymod_transmission_matrix(population_ref)
  scale <- ngm_eigenvalue(m_polymod_ref, population_ref) /
    ngm_eigenvalue(make_matrix(population_ref), population_ref)

  m <- scale * make_matrix(population_ref)
  stopifnot(all(is.finite(m)), all(m >= 0))
  list(matrix = add_carehome_contacts(m), scale = scale)
}
