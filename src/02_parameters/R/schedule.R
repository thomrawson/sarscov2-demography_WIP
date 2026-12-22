## Vaccine schedule builder (revision plan, codebase change 2).
##
## A scenario's schedule is supply x allocation:
##   supply     - how many doses are given each day
##     observed      : the observed regional schedule (S1, historic supply)
##     scaled_total  : observed doses x total population growth (S2)
##     scaled_by_age : observed doses x age-specific population growth
##                     (keeps the observed age pattern; old "baseline_scaled_up").
##                     With a queue, the day's doses are pooled across ages first
##     scaled_by_age_even  : as many doses as scaled_by_age by the end, in each
##                     region, with the observed timing: every day's doses x one
##                     constant (doses 1 and 2 together, boosters separately).
##                     scaled_by_age is ahead of this early on, because the
##                     first doses went to the ages that grow most. Queues only
##     scaled_total_plus30 : scaled_total x 1.3. In 2047 about 23% more doses are
##                     given than in 2020-22: everyone willing is reached and
##                     the rest go unused. Shows where extra doses stop being
##                     used, not the most vaccination could achieve. Queues only
##     none          : no vaccination
##   allocation - who receives them
##     observed      : keep the observed age-by-day pattern
##     jcvi          : JCVI queue, oldest first (Q1)
##     younger_first : under-50s (ages 15-49) ahead of 50-69s (Q2). JCVI groups
##                     1-4 and at-risk 16-64, then 40-49, 30-39, 15-29, then
##                     65-69, 60-64, 55-59, 50-54. Ages 5-14 are vaccinated as
##                     under oldest first: the same doses on the same days as in
##                     jcvi, so that the two orders differ only at ages 15+
##   Neither queue has a start date for children, so both reach ages 10-14 earlier
##   than the real rollout did. In younger_first, ages 15-17 go with 18-29: the
##   model's 15-19 band cannot separate them.
##
## Old vaccine_assumptions values map to:
##   baseline                           = observed      x observed
##   no_vaccines                        = none          x observed
##   reallocate_same_number             = observed      x jcvi
##   baseline_scaled_up                 = scaled_by_age x observed
##   baseline_scaled_up_and_reallocated = scaled_total  x jcvi

vaccine_supply_options <- c("observed", "scaled_total", "scaled_by_age",
                            "scaled_by_age_even", "scaled_total_plus30", "none")
vaccine_allocation_options <- c("observed", "jcvi", "younger_first")

## Columns of sircovid::vaccine_priority_proportion(), in JCVI order:
##  1 care homes, 2 80+ and health workers, 3 75-79, 4 70-74 and CEV,
##  5 65-69, 6 at-risk 16-64, 7 60-64, 8 55-59, 9 50-54,
## 10 40-49, 11 30-39, 12 everyone else under 30 (ages 5-29 here)
priority_order_younger_first <- c(1, 2, 3, 4, 6, 10, 11, 12, 5, 7, 8, 9)
child_bands <- 1:3 # 0-4, 5-9, 10-14: outside the younger_first queue


## Queue uptake ceilings (D-002): observed first-dose coverage by the end
## date, by region and the 17 model age bands, as a share of the model's 2020
## population, capped at 1. The same proportions are used for every
## population. sircovid's scheduler gives dose 2 to everyone who had dose 1;
## boosters get their own proportion of the dose-1 target (see below).
## Returns one row per age band.
observed_dose1_uptake <- function(data_vaccination, region, date) {
  age_bands <- seq(0, 80, by = 5)
  d <- data_vaccination[data_vaccination$region == region &
                          !is.na(data_vaccination$age_band_min) &
                          as.Date(data_vaccination$date) <= as.Date(date), ]
  d$age_band_min[d$age_band_min == 16] <- 15
  first_doses <- tapply(d$first_dose, factor(d$age_band_min, age_bands), sum,
                        na.rm = TRUE)
  first_doses[is.na(first_doses)] <- 0
  boosters <- tapply(d$third_dose, factor(d$age_band_min, age_bands), sum,
                     na.rm = TRUE)
  boosters[is.na(boosters)] <- 0
  population_2020 <- sircovid:::sircovid_population(region)
  coverage <- as.numeric(first_doses) / population_2020
  ret <- data.frame(region = region,
                    age_band = sircovid:::sircovid_age_bins()$start,
                    first_doses = as.numeric(first_doses),
                    population_2020 = population_2020,
                    coverage_observed = coverage,
                    uptake = pmin(coverage, 1),
                    capped = coverage > 1)
  ## Booster ceilings: observed booster (third-dose) coverage as a share of
  ## the dose-1 ceiling, passed to sircovid as booster_proportion (its booster
  ## target is the dose-1 target x this). Where observed booster coverage
  ## exceeds the dose-1 ceiling (75-79 in most regions) the cap leaves a few
  ## boosters unused at the end of the run (South West: 10.4k, 0.3%).
  ret$boosters <- as.numeric(boosters)
  ret$booster_coverage_observed <- ret$boosters / population_2020
  ratio <- ifelse(ret$uptake > 0, ret$booster_coverage_observed / ret$uptake, 0)
  ret$booster_proportion <- pmin(ratio, 1)
  ret$booster_capped <- ratio > 1
  for (i in which(ret$booster_capped)) {
    message(sprintf("  - queue booster proportion capped at 1: %s, age band %d+ (ratio %.4f)",
                    region, ret$age_band[i], ratio[i]))
  }
  for (i in which(ret$capped)) {
    message(sprintf("  - queue uptake capped at 1: %s, age band %d+ (observed %.4f)",
                    region, ret$age_band[i], ret$coverage_observed[i]))
  }
  ret
}


## Minimum time between dose 2 and a booster (D-006): six months, reduced to
## three months by the JCVI advice published on 29 November 2021. Source:
## https://www.gov.uk/government/news/all-adults-to-be-offered-covid-19-boosters-by-end-of-january
booster_interval_days <- c(182, 91)
booster_interval_change <- as.Date("2021-11-29")


## Booster allocation for every priority queue, JCVI and younger-first (D-006). sircovid's scheduler
## fills each group up to its booster ceiling without looking at second doses,
## and the model then holds back boosters for people who are not eligible. Here
## eligibility is checked when the schedule is planned:
##  - an age band gets boosters only up to the number of its people who had
##    dose 2 at least the minimum interval earlier and are not yet boosted;
##  - what a group cannot use that day passes to the next group in the queue;
##  - no group exceeds its booster ceiling (D-003), given by `target`;
##  - doses that no group can use that day stay in stock for the next day. What
##    is left at the end is supply beyond willing, eligible demand.
## Within a priority group doses are shared between age bands in proportion to
## the people still to be boosted, as in sircovid.
##   dose2          age band x day, dose 2 given
##   daily_boosters supply on each day
##   target         age band x priority group, people to boost, in queue order
##   interval_days  minimum interval before and from booster_interval_change
allocate_boosters <- function(dose2, daily_boosters, target, dates,
                              interval_days = booster_interval_days) {
  n_days <- length(daily_boosters)
  stopifnot(ncol(dose2) == n_days, length(dates) == n_days,
            nrow(target) == nrow(dose2))
  cumulative_dose2 <- t(apply(dose2, 1, cumsum))
  interval <- ifelse(dates < booster_interval_change,
                     interval_days[1], interval_days[2])
  boosters <- array(0, dim(dose2))
  boosted <- numeric(nrow(dose2))
  stock <- 0
  for (t in seq_len(n_days)) {
    supply <- daily_boosters[t] + stock
    stock <- 0
    if (supply <= 0) next
    eligible <- if (t > interval[t]) {
      pmax(cumulative_dose2[, t - interval[t]] - boosted, 0)
    } else {
      numeric(nrow(dose2))
    }
    for (i in seq_len(ncol(target))) {
      available <- pmin(target[, i], eligible)
      if (supply >= sum(available)) {
        given <- available
        supply <- supply - sum(given)
      } else {
        given <- share_doses(supply, target[, i], available)
        supply <- 0
      }
      target[, i] <- target[, i] - given
      eligible <- eligible - given
      boosted <- boosted + given
      boosters[, t] <- boosters[, t] + given
      if (supply <= 0) break
    }
    stock <- supply
  }
  boosters
}


## Share n doses in proportion to `weight`, with at most `available` per age
## band; what a band cannot take is shared between the others
share_doses <- function(n, weight, available) {
  given <- numeric(length(weight))
  open <- available > 0
  repeat {
    share <- numeric(length(weight))
    share[open] <- round(n * weight[open] / sum(weight[open]))
    over <- open & share > available
    if (!any(over)) break
    given[over] <- available[over]
    n <- n - sum(available[over])
    open <- open & !over
    if (n <= 0 || !any(open)) return(given)
  }
  given[open] <- share[open]
  given
}


## Multiply a daily series by one constant so that it sums to `total`. Rounded
## on the cumulative series, so that the total is exact
scale_to_total <- function(daily, total) {
  diff(c(0, round(cumsum(daily) * total / sum(daily))))
}


## Supply, step 1: the observed age x dose x day array, scaled
scale_supply <- function(doses, supply, population_scenario, population_ref) {
  growth_total <- sum(population_scenario) / sum(population_ref)
  if (supply == "none") {
    array(0, dim = dim(doses))
  } else if (supply %in% c("scaled_by_age", "scaled_by_age_even")) {
    growth_by_age <- population_scenario / population_ref
    round(doses * c(growth_by_age, 0, 0)) # CHW and CHR get none
  } else if (supply == "scaled_total") {
    round(doses * growth_total)
  } else if (supply == "scaled_total_plus30") {
    round(doses * growth_total * 1.3)
  } else {
    doses
  }
}


## Supply, step 2, for the queues: pool the scaled doses over ages into two
## daily series, doses 1 and 2 together and boosters
pool_supply <- function(doses, supply, doses_observed) {
  pool <- function(d) {
    daily <- colSums(d, dims = 1L)
    list(primary = colSums(daily[-3, ], dims = 1L), boosters = daily[3, ])
  }
  pooled <- pool(doses)
  if (supply == "scaled_by_age_even") {
    ## `doses` is scaled by age here: keep its totals, not its timing
    pooled <- Map(function(observed, by_age) scale_to_total(observed, sum(by_age)),
                  pool(doses_observed), pooled)
  }
  pooled
}


build_schedule <- function(schedule_observed, supply, allocation, region,
                           population, queue_uptake,
                           queue_booster_proportion = rep(1, 17),
                           vaccine_eligibility_min_age,
                           mean_days_between_doses) {
  stopifnot(supply %in% vaccine_supply_options,
            allocation %in% vaccine_allocation_options)
  if (supply == "none" && allocation != "observed") {
    stop("vaccine_supply 'none' only combines with vaccine_allocation 'observed'")
  }
  if (supply %in% c("scaled_by_age_even", "scaled_total_plus30") && allocation == "observed") {
    stop("vaccine_supply '", supply, "' only combines with a queue ('jcvi', 'younger_first')")
  }

  ## population is NULL for rtm_baseline: the model's own (2020) population
  population_ref <- sircovid:::sircovid_population(region)
  population_scenario <- if (is.null(population)) population_ref else population

  ## 1. Supply
  doses <- scale_supply(schedule_observed$doses, supply, population_scenario, population_ref)

  schedule <- schedule_observed
  schedule$doses <- doses
  if (allocation == "observed") {
    return(schedule)
  }

  ## 2. Allocation: pool the daily doses and give them out by priority queue
  pooled <- pool_supply(doses, supply, schedule_observed$doses)
  daily_doses_value <- pooled$primary
  booster_daily_doses_value <- pooled$boosters

  vaccine_eligibility <- sircovid::vaccine_eligibility(vaccine_eligibility_min_age)
  stopifnot(length(queue_uptake) == 17, all(queue_uptake >= 0 & queue_uptake <= 1))
  stopifnot(length(queue_booster_proportion) == 17,
            all(queue_booster_proportion >= 0 & queue_booster_proportion <= 1))
  uptake <- c(queue_uptake, 0, 0) * vaccine_eligibility # CHW and CHR: none
  ## Same target for every population, including 2020 (D-001 part 1): the
  ## model has no care-home population (carehome_beds = 0), so CHW and CHR
  ## get 0. sircovid::vaccine_priority_population(region) would send doses
  ## to the empty care-home groups and take residents out of the 80+ target.
  priority_population <-
    round(sircovid::vaccine_priority_proportion(uptake = uptake) *
            c(population_scenario, 0, 0))
  stopifnot(ncol(priority_population) == length(priority_order_younger_first))

  booster_supply <- sum(booster_daily_doses_value)
  child_doses <- array(0, dim(doses[child_bands, , ]))
  if (allocation == "younger_first") {
    ## Children get exactly their jcvi doses; the queue shares out the rest
    child_doses <- build_schedule(
      schedule_observed, supply, "jcvi", region, population, queue_uptake,
      queue_booster_proportion, vaccine_eligibility_min_age,
      mean_days_between_doses)$doses[child_bands, , ]
    child_daily <- colSums(child_doses, dims = 1L)
    daily_doses_value <- daily_doses_value - colSums(child_daily[1:2, ])
    booster_daily_doses_value <- booster_daily_doses_value - child_daily[3, ]
    if (any(daily_doses_value < 0) || any(booster_daily_doses_value < 0)) {
      stop("Children's doses exceed the day's supply: ", region)
    }
    priority_population[child_bands, ] <- 0
    priority_population <-
      priority_population[, priority_order_younger_first, drop = FALSE]
  }

  schedule <- sircovid::vaccine_schedule_future(
    schedule_observed$date,
    daily_doses_value,
    mean_days_between_doses,
    priority_population,
    booster_daily_doses_value = booster_daily_doses_value,
    booster_proportion = c(queue_booster_proportion, 0, 0)
  )

  ## 3. Boosters: replace sircovid's allocation by one that checks eligibility
  boosters <- function(...) {
    allocate_boosters(
      dose2 = schedule$doses[, 2, ],
      daily_boosters = booster_daily_doses_value,
      target = round(priority_population * c(queue_booster_proportion, 0, 0)),
      dates = as.Date("2019-12-31") + schedule$date + seq_along(booster_daily_doses_value) - 1,
      ...)
  }
  ## Totals for 10_booster_feasibility, with the number that could have been
  ## allocated if no minimum interval applied (dose 2 still required)
  booster_allocation <- c(supplied = booster_supply,
                          allocated_without_interval = sum(boosters(interval_days = c(0, 0))) +
                            sum(child_doses[, 3, ]))
  schedule$doses[, 3, ] <- boosters()
  if (allocation == "younger_first") {
    stopifnot(sum(schedule$doses[child_bands, , ]) == 0)
    schedule$doses[child_bands, , ] <- child_doses
  }
  attr(schedule, "booster_allocation") <- booster_allocation
  schedule
}
