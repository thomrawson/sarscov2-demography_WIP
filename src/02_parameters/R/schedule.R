## Vaccine schedule builder (revision plan, codebase change 2).
##
## A scenario's schedule is supply x allocation:
##   supply     - how many doses are given each day
##     observed      : the observed regional schedule (S1, historic supply)
##     scaled_total  : observed doses x total population growth (S2)
##     scaled_by_age : observed doses x age-specific population growth
##                     (keeps the observed age pattern; old "baseline_scaled_up")
##     none          : no vaccination
##   allocation - who receives them
##     observed      : keep the observed age-by-day pattern
##     jcvi          : JCVI queue, oldest first (Q1)
##     younger_first : JCVI groups 1-4 and at-risk 16-64, then 40-49, 30-39,
##                     18-29, then 65-69, 60-64, 55-59, 50-54 (Q2)
##
## Old vaccine_assumptions values map to:
##   baseline                           = observed      x observed
##   no_vaccines                        = none          x observed
##   reallocate_same_number             = observed      x jcvi
##   baseline_scaled_up                 = scaled_by_age x observed
##   baseline_scaled_up_and_reallocated = scaled_total  x jcvi

vaccine_supply_options <- c("observed", "scaled_total", "scaled_by_age", "none")
vaccine_allocation_options <- c("observed", "jcvi", "younger_first")

## Columns of sircovid::vaccine_priority_proportion(), in JCVI order:
##  1 care homes, 2 80+ and health workers, 3 75-79, 4 70-74 and CEV,
##  5 65-69, 6 at-risk 16-64, 7 60-64, 8 55-59, 9 50-54,
## 10 40-49, 11 30-39, 12 18-29
priority_order_younger_first <- c(1, 2, 3, 4, 6, 10, 11, 12, 5, 7, 8, 9)


build_schedule <- function(schedule_observed, supply, allocation, region,
                           population, vaccine_uptake,
                           vaccine_eligibility_min_age,
                           mean_days_between_doses) {
  stopifnot(supply %in% vaccine_supply_options,
            allocation %in% vaccine_allocation_options)
  if (supply == "none" && allocation != "observed") {
    stop("vaccine_supply 'none' only combines with vaccine_allocation 'observed'")
  }
  if (supply == "scaled_by_age" && allocation != "observed") {
    stop("vaccine_supply 'scaled_by_age' only combines with vaccine_allocation 'observed'")
  }

  ## population is NULL for rtm_baseline: the model's own (2020) population
  population_ref <- sircovid:::sircovid_population(region)
  population_scenario <- if (is.null(population)) population_ref else population

  ## 1. Supply
  doses <- schedule_observed$doses
  if (supply == "none") {
    doses <- array(0, dim = dim(doses))
  } else if (supply == "scaled_by_age") {
    growth_by_age <- population_scenario / population_ref
    doses <- round(doses * c(growth_by_age, 0, 0)) # CHW and CHR get none
  } else if (supply == "scaled_total") {
    growth_total <- sum(population_scenario) / sum(population_ref)
    doses <- round(doses * growth_total)
  }

  schedule <- schedule_observed
  schedule$doses <- doses
  if (allocation == "observed") {
    return(schedule)
  }

  ## 2. Allocation: pool the daily doses and give them out by priority queue
  daily_doses_value <- colSums(doses, dims = 1L)
  booster_daily_doses_value <- daily_doses_value[3, ]
  daily_doses_value <- colSums(daily_doses_value[-3, ], dims = 1L)

  vaccine_eligibility <- sircovid::vaccine_eligibility(vaccine_eligibility_min_age)
  uptake <- vaccine_uptake[, 1] * vaccine_eligibility
  ## Same target for every population, including 2020 (D-001 part 1): the
  ## model has no care-home population (carehome_beds = 0), so CHW and CHR
  ## get 0. sircovid::vaccine_priority_population(region) would send doses
  ## to the empty care-home groups and take residents out of the 80+ target.
  priority_population <-
    round(sircovid::vaccine_priority_proportion(uptake = uptake) *
            c(population_scenario, 0, 0))
  stopifnot(ncol(priority_population) == length(priority_order_younger_first))

  if (allocation == "younger_first") {
    priority_population <-
      priority_population[, priority_order_younger_first, drop = FALSE]
  }

  sircovid::vaccine_schedule_future(
    schedule_observed$date,
    daily_doses_value,
    mean_days_between_doses,
    priority_population,
    booster_daily_doses_value = booster_daily_doses_value
  )
}
