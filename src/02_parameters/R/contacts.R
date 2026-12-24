## Contact-matrix override (revision plan, codebase change 8).
##
## contact_assumptions:
##   polymod            : no override; sircovid builds p$m itself (default)
##   polymod_via_hook   : test only. Default POLYMOD sent through the hook;
##                        must reproduce the unhooked run exactly
##   reconnect          : Reconnect 2024-25 (D1, treatment C of D-008). All
##                        contacts, with the aggregate ones placed across the
##                        single years of their reported band in proportion to
##                        the age distribution observed among the individually
##                        reported contacts (D-008 decision 3). Primary.
##   reconnect_individual : Reconnect using only the individually reported
##                        contacts, which are the ones carrying an exact age
##                        (treatment A of D-008, the survey authors' own
##                        approach). Reported sensitivity; it gives older ages
##                        more weight than treatment C and so a larger ageing
##                        effect, which is why C leads
##   flu_susceptibility : POLYMOD with children more susceptible (E4)
##   flu_2009_susceptibility : POLYMOD with children more susceptible AND the
##                        over-50s largely immune, the 2009 pandemic pattern (E2)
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
                                "reconnect_individual", "flu_susceptibility",
                                "flu_2009_susceptibility")


## E2 and E4: age-specific susceptibility (revision plan, Module E).
##
## SOURCE. Cauchemez et al. 2009, NEJM, doi 10.1056/NEJMoa0905498: relative
## susceptibility to 2009 pandemic A(H1N1) among household contacts, against
## 19-50-year-olds as the reference. Contacts aged 18 or under were 1.96 times
## as susceptible (95% CrI 1.05-3.78); those over 50 were 0.17 times as
## susceptible (95% CrI 0.02-0.92), reflecting pre-existing immunity in older
## people born before the circulation of related strains.
##
## The susceptibility of age group i multiplies ROW i of the transmission
## matrix, which is the rate at which group i acquires infection (the force of
## infection on group i is the row sum over infectious groups). The matrix is
## then normalised by the usual factor so that the model's 2020 R is unchanged,
## exactly as for D1. Matching R does not hold the size of the epidemic: against
## A1 (England, 2,000 draws), E2_2020 has 0.74 of the infections and 0.09 of the
## deaths, and E4_2020 has 0.82 and 0.51. Only the 2047/2020 contrast within
## each scenario is interpreted.
##
## Model group boundaries do not match the published ones exactly. 15-19 is
## assigned to the "18 or under" band (4 of its 5 years: ages 15 to 18), and
## the over-50 band starts at the model's 50-54 group (D-010 amendment 2; see
## susceptibility_profile below).
##
## E4 applies the child elevation ONLY. E2 applies both, so that the two
## scenarios separate "children are more susceptible" (E4) from the full 2009
## pattern, in which older people were largely spared infection (E2). The 0.17
## is a strong assumption with a wide interval and is the single most
## influential number in E2; it is quoted in the SI with its interval.
susceptibility_child <- 1.96
susceptibility_older <- 0.17

susceptibility_profile <- function(contact_assumptions) {
  child <- 1:4      # 0-4, 5-9, 10-14, 15-19
  adult <- 5:10     # 20-24 to 45-49
  older <- 11:17    # 50-54 to 80+
  sigma <- rep(1, 17)
  sigma[child] <- susceptibility_child
  ## Where the older-age reduction starts: 50+, the nearest whole model band
  ## to Cauchemez's "older than 50" (D-010 amendment 2). 50-54 straddles the
  ## cut, and a faithful population weighting would give it
  ## 0.8 x 0.17 + 0.2 x 1 = 0.336; it is NOT used. Module E scenarios are
  ## archetypes inspired by historic epidemics, not reconstructions, and a
  ## weighted straddle would be false precision against an estimate whose
  ## interval runs 0.02 to 0.92.
  ##
  ## Earlier builds used 55+, and a 65+ variant was built as an alternative.
  ## Both are superseded. 65+ was rejected although it fitted England's 2009
  ## attack rates better: attack rate is susceptibility x contacts, so the
  ## observed drop at 65+ does not locate the SUSCEPTIBILITY boundary there,
  ## and the model already carries the contact structure. Fitting it would
  ## hand-correct what the contact matrix is meant to produce. E2 therefore
  ## over-suppresses 45-64 relative to England 2009 (0.28 against 0.57 under
  ## the 55+ build), which is reported as a limitation: a household
  ## susceptibility estimate does not transfer cleanly to population mixing.
  if (contact_assumptions == "flu_2009_susceptibility") {
    sigma[older] <- susceptibility_older
  }
  stopifnot(length(sigma) == 17, all(sigma > 0),
            all(sigma[adult] == 1))
  message(sprintf("  - susceptibility profile (%s): %s",
                  contact_assumptions, paste(unique(sigma), collapse = ", ")))
  sigma
}


## Reconnect 2024-25 UK social contact survey (D1).
##   Jarvis et al., Reconnect: https://doi.org/10.5281/zenodo.16845074 (CC-BY-4.0)
##   code: https://github.com/cmmid/reconnect_uk_social_contact_survey
## data/reconnect_participants.csv  part_id, part_age (13,238 participants)
## data/reconnect_contacts.csv      part_id and either an exact contact age or
##                                  the reported band (117,472 contacts)
##
## 50,593 contacts (43%) were reported individually and carry an exact age.
## The other 66,879 were reported in aggregate and carry only a broad band
## (0-17, 18-64 or 65-91), mostly at "other places". The survey's own
## age-structured matrices use the exact ages only; that drops 57% of real
## contacts, and unevenly, because older participants reported a far larger
## share of their contacts individually (73% at 80+ against 34% at 10-14).
## After normalisation that inflates older ages, so D-008 places the aggregate
## contacts instead (treatment C) and keeps the authors' approach as a
## sensitivity (treatment A).
##
## The placement is a deterministic fractional split, not a random draw: each
## aggregate contact contributes a fraction of itself to every model age band
## overlapping its reported band. A seeded draw would have the same
## expectation but adds Monte Carlo noise, and any draw from R's RNG inside the
## pipeline risks the posterior pairing between scenarios (rule 7).
reconnect_bands <- c("0-17", "18-64", "65-91")

## Weights for the within-band placement: the age distribution OBSERVED among
## the contacts that were reported individually, by single year of age
## (D-008 decision 3 and its amendment of 2026-12-17).
##
## The contact's exact age is missing data, so the imputation uses the observed
## conditional distribution of that variable, not the population marginal.
## Weighting by population instead would make the per-capita contact rate flat
## across the 65-91 band by construction (contacts proportional to N gives
## contacts/N constant), which is POLYMOD's copied-down 70+ artefact spread over
## a wider range: the very assumption D1 exists to remove.
##
## The distribution is estimated SEPARATELY for participants under 50 and aged
## 50 or over, because a single pooled mix is biased by who reported what.
## 65.0% of the individually reported 65+ contacts come from participants aged
## 50+, while 73.8% of the aggregate 65-91 contacts come from participants under
## 50; contact is age-assortative, so the pooled mix carries older people's
## contact pattern into younger people's aggregate reports. The two sub-mixes
## differ materially: of a 65-91 aggregate contact, the share placed in 80+ is
## 0.155 for participants under 50 and 0.234 for 50+ (pooled: 0.206). See
## handoff/D1_within_band_mix_by_participant_age.csv.
##
## Two groups, not seventeen: see reconnect_participant_groups() below. Within a
## group the mix is still pooled over participant ages, so some assortativity in
## the aggregate portion remains unrepresented. That residual is a known
## approximation, recorded rather than hidden.
reconnect_contact_age_weights <- function(contacts, keep = NULL) {
  if (!is.null(keep)) {
    contacts <- contacts[keep, ]
  }
  exact <- contacts$cnt_age_exact[!is.na(contacts$cnt_age_exact)]
  out <- setNames(numeric(100), as.character(0:99))
  tab <- table(exact)
  out[names(tab)] <- as.numeric(tab)
  stopifnot(sum(out) == length(exact), sum(out) > 0)
  out
}


## Participant age groups within which the mix is estimated (see above): the
## aggregate reports come mostly from younger participants while the exact-age
## reports of older people come mostly from older participants, and contact is
## age-assortative, so one pooled mix would place young people's aggregate
## contacts too far up the age range. Two groups only, split at 50: it leaves
## 1,519 and 2,819 individually reported contacts aged 65+ to estimate from,
## where a 17-band split would leave tens.
reconnect_participant_groups <- function(participant_age) {
  ifelse(participant_age < 50, "under_50", "50_plus")
}


## Total contacts reported by participants in model band i to model band j.
## Age bands above the survey's top reported age are reached only through the
## 65-91 band's population weights.
reconnect_contact_counts <- function(treatment) {
  age_bins <- sircovid:::sircovid_age_bins()
  n <- length(age_bins$start)
  band_of <- function(age) pmin(findInterval(age, age_bins$start), n)
  participants <- read.csv("data/reconnect_participants.csv")
  contacts <- read.csv("data/reconnect_contacts.csv")
  stopifnot(!anyNA(participants$part_age), all(contacts$part_id %in% participants$part_id))

  part_band <- band_of(participants$part_age)
  n_participants <- tabulate(part_band, n)
  band_of_contact <- part_band[match(contacts$part_id, participants$part_id)]
  exact <- !is.na(contacts$cnt_age_exact)

  counts <- matrix(0, n, n)
  tab <- table(band_of_contact[exact], band_of(contacts$cnt_age_exact[exact]))
  counts[cbind(as.integer(rownames(tab))[row(tab)],
               as.integer(colnames(tab))[col(tab)])] <- as.vector(tab)

  if (treatment == "all") {
    age_of_reporter <- participants$part_age[match(contacts$part_id,
                                                   participants$part_id)]
    group <- reconnect_participant_groups(age_of_reporter)
    reported <- paste(contacts$cnt_age_est_min, contacts$cnt_age_est_max)
    for (g in unique(group)) {
      ## the mix is estimated from this group's own individually reported
      ## contacts, and applied only to this group's aggregate reports
      weight <- reconnect_contact_age_weights(contacts, group == g)
      for (b in unique(reported[!exact & group == g])) {
        k <- !exact & group == g & reported == b
        years <- do.call(seq, as.list(as.numeric(strsplit(b, " ")[[1]])))
        w <- weight[as.character(years)]
        stopifnot(sum(w) > 0)
        ## fraction of one such contact falling in each model band
        share <- tapply(w / sum(w), band_of(years), sum)
        by_participant <- tabulate(band_of_contact[k], n)
        for (j in names(share)) {
          counts[, as.integer(j)] <- counts[, as.integer(j)] +
            by_participant * share[[j]]
        }
      }
    }
  }
  list(counts = counts, n_participants = n_participants)
}


## Per-capita transmission matrix (17 x 17) from contact counts, built exactly
## as socialmixr::contact_matrix(symmetric = TRUE) does and verified against
## it: mean contacts per participant, reciprocity-corrected with the survey
## population, then divided by the population of the contacted group.
reconnect_transmission_matrix <- function(population, treatment) {
  age_bins <- sircovid:::sircovid_age_bins()
  x <- reconnect_contact_counts(treatment)
  m <- x$counts / x$n_participants
  symmetric <- (m * population + t(m * population)) / (2 * population)
  transmission <- sweep(symmetric, 2, population, "/")
  nms <- sprintf("[%d,%d)", age_bins$start, age_bins$end)
  dimnames(transmission) <- list(nms, nms)
  stopifnot(all(is.finite(transmission)), all(transmission >= 0))
  transmission
}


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


## Dominant eigenvalue of diag(population) %*% m: the population-weighted
## contact matrix. This is NOT the model.s next-generation matrix, which is
## diag(w * N) %*% m with w the infectivity-weighted mean infectious duration
## (see transform.R). It is kept only to report the conventional
## contact-eigenvalue normalisation that D-009 declined to use.
unweighted_contact_eigenvalue <- function(m, population) {
  max(Mod(eigen(population * m, only.values = TRUE)$values))
}


## Returns, for the scenario being built:
##   matrix      19 x 19 UNNORMALISED override (NULL for plain polymod)
##   reference   the 2020-population matrices and population that
##               transform.R needs to compute the normalising scalar
##   scale_unweighted_contact  the factor that WOULD match the plain contact
##               eigenvalue; reported only, no longer applied (see below)
##
## The scalar actually applied is computed in transform.R, because it matches
## the model's own R and therefore needs the fitted parameters. The plain
## contact eigenvalue is not the model's next-generation eigenvalue: the model
## weights each age group by its infectivity-weighted mean infectious duration,
## which is about 40% lower in children (shape 0.598, 0.624, 0.699, 0.824, 1,
## 1, ... identical in every region and posterior draw). Matching the contact
## eigenvalue therefore left the 2020 R at 0.96 of POLYMOD's for Reconnect C
## and 1.03 for A. Matching the model's R instead makes the 2020 R exact and
## leaves the contact eigenvalue 3.5-4.1% above POLYMOD's; the two cannot both
## hold.
##
## SCOPE OF THE CLAIM. One scalar fixes one quantity: R. The D1 arm is
## R-MATCHED to the fitted 2020 baseline, not a validated replay of it. Over the
## whole period, Reconnect C in 2020 (D1_2020 against A1, England, 2,000 draws)
## has the same number of deaths (all deaths 1.00, hospital deaths 1.02) but 6%
## more admissions and 8% more infections, because the mixing structure differs.
## The timing of deaths differs too: 0.96 before Delta, 1.23 in Delta and 1.12 in
## Omicron (D-008 amendment 3). Do not describe any D1 run as reproducing the
## observed epidemic.
build_contact_matrix <- function(contact_assumptions, region, population) {
  stopifnot(contact_assumptions %in% contact_assumption_options)
  if (contact_assumptions == "polymod") {
    return(list(matrix = NULL, reference = NULL,
                scale_unweighted_contact = 1))
  }

  make_matrix <- switch(
    contact_assumptions,
    polymod_via_hook = function(pop) polymod_transmission_matrix(pop),
    reconnect = function(pop) reconnect_transmission_matrix(pop, "all"),
    reconnect_individual = function(pop)
      reconnect_transmission_matrix(pop, "individual"),
    flu_susceptibility = function(pop)
      sweep(polymod_transmission_matrix(pop), 1,
            susceptibility_profile(contact_assumptions), "*"),
    flu_2009_susceptibility = function(pop)
      sweep(polymod_transmission_matrix(pop), 1,
            susceptibility_profile(contact_assumptions), "*"))

  ## The matrix is built on the SCENARIO population and the normalising
  ## factor on the 2020 population (plan change 8; D-008 decision 4).
  ##
  ## Building it on the scenario population is what an unhooked run does.
  ## sircovid:::sircovid_transmission_matrix(region, population) uses the
  ## population it is passed whenever its cache is empty
  ## (population <- population %||% sircovid_population(region)), and
  ## transform.R passes baseline$population. Every SLURM job is a fresh
  ## process, and 03 calls clear_cache() first, so a projected POLYMOD run
  ## rebuilds the matrix with socialmixr's reciprocity correction on its own
  ## population. The override must do the same, or D1_2047 would differ from
  ## its reference by Reconnect AND by a change of projection method.
  ##
  ## Do not be misled by a one-process test: the cache is keyed by region
  ## only (rule 5), so once a 2020 matrix is built, a request for the 2047
  ## matrix returns the 2020 one. That is why f406fef, which built the
  ## override on the 2020 population, appeared to reproduce the unhooked run.
  ##
  ## The normalising factor is built from the 2020 population and is
  ## therefore the same in every scenario: ageing must be allowed to change
  ## R, and recomputing the factor per scenario would scale that effect away.
  ## The reference matrices below are what transform.R normalises against;
  ## they are always the 2020 ones, whatever population the run uses. The
  ## factor is per region, because the matrices are built per region
  ## (socialmixr's reciprocity correction uses the regional population) and
  ## beta was fitted per region, so each region's 2020 R must match the
  ## POLYMOD value its own fit was calibrated against.
  population_ref <- sircovid:::sircovid_population(region)
  population_scenario <- if (is.null(population)) population_ref else population
  m_polymod_ref <- polymod_transmission_matrix(population_ref)
  m_override_ref <- make_matrix(population_ref)

  m <- make_matrix(population_scenario)
  stopifnot(all(is.finite(m)), all(m >= 0))
  list(matrix = add_carehome_contacts(m),
       reference = list(polymod = add_carehome_contacts(m_polymod_ref),
                        override = add_carehome_contacts(m_override_ref),
                        population = population_ref),
       scale_unweighted_contact =
         unweighted_contact_eigenvalue(m_polymod_ref, population_ref) /
           unweighted_contact_eigenvalue(m_override_ref, population_ref))
}
