## Checks on the vaccine schedules (Fig. 4: how supply must change by 2047).
## Rebuilds schedules with the current src/02_parameters/R/schedule.R from stored
## 02_parameters runs; no simulation. Usage, from the repo root:
##   Rscript analysis/check_vaccine_supply.R
## 1. Every scenario with a 02 run found by 10_booster_feasibility (and so every
##    supply x allocation x population in use) gives an identical schedule
## 2. scaled_by_age and scaled_by_age_even supply the same doses in every region;
##    the pooled daily scaled_by_age supply is that of A2_scaled_by_age; in the
##    2020 population scaled_by_age x jcvi is B1
## 3. handoff/vaccine_supply_by_region.csv: doses supplied, given and unused
##    handoff/vaccine_early_coverage.csv: scheduled first-dose coverage by age,
##    with the real rollout (A1) for reference
## 4. handoff/vaccine_under20_timing.csv: when the queue reaches ages 10-14 and
##    15-19, against the real rollout. Neither queue has a later start for
##    under-18s: ages 5-29 go together, last, and 5-14 are the same in both orders
## "Unused" is supply that no willing, eligible person was left to take. Both
## tables are what is scheduled; the model gives very slightly more (0.4-0.9
## coverage points).

suppressMessages(library(sircovid))
source("src/02_parameters/R/schedule.R")
date_end <- "2022-02-24"
eligibility_min_age <- 5 # as in 02_parameters/R/baseline.R
days_between_doses <- 77

task10 <- tail(sort(list.files("draft/10_booster_feasibility")), 1)
runs_dir <- file.path("draft/10_booster_feasibility", task10, "runs")
registry <- read.csv("scenarios.csv", stringsAsFactors = FALSE)
vaccination <- read.csv(file.path("draft/02_parameters",
                                  tail(sort(list.files("draft/02_parameters")), 1), "data_vaccination.csv"))
vaccination$date <- as.Date(vaccination$date)
base_of <- function(id) readRDS(file.path(runs_dir, id, "parameters_base.rds"))

a1 <- base_of("A1")
regions <- names(a1)
observed <- lapply(a1, `[[`, "vaccine_schedule")
uptake <- lapply(setNames(regions, regions), function(r)
  suppressMessages(observed_dose1_uptake(vaccination, r, date_end)))
rebuild <- function(r, supply, allocation, population) {
  build_schedule(observed[[r]], supply, allocation, r, population, uptake[[r]]$uptake,
                 uptake[[r]]$booster_proportion, eligibility_min_age, days_between_doses)
}
same <- function(x, y) isTRUE(all.equal(unname(x), unname(y), tolerance = 0, check.attributes = FALSE))

## 1. Existing scenarios
## The stored younger_first runs (C2, C3, C4) had ages 5-14 ahead of 50-69s: they are
## superseded and left out until 10 is re-run (see check_younger_first_order.R)
old_order <- registry$scenario_id[registry$vaccine_allocation == "younger_first"]
if (task10 > "20261222-121544-61850bb6") old_order <- character(0)
stored <- setdiff(intersect(list.files(runs_dir), registry$scenario_id), old_order)
ok <- vapply(stored, function(id) {
  s <- registry[registry$scenario_id == id, ]
  b <- base_of(id)
  all(vapply(regions, function(r)
    same(rebuild(r, s$vaccine_supply, s$vaccine_allocation, b[[r]]$population)$doses,
         b[[r]]$vaccine_schedule$doses), TRUE))
}, TRUE)
message("1. Identical schedules: ", sum(ok), " of ", length(ok), " stored scenarios; ",
        nrow(unique(registry[registry$scenario_id %in% stored, c("vaccine_supply", "vaccine_allocation")])),
        " supply x allocation combinations")
if (!all(ok)) stop("Changed: ", paste(stored[!ok], collapse = ", "))

## 2 and 3. Supply rules in the 2047 central population
population <- lapply(base_of("A2_central"), `[[`, "population")
by_age <- lapply(base_of("A2_scaled_by_age"), `[[`, "vaccine_schedule")
b1 <- base_of("B1")
stopifnot(vapply(regions, function(r)
  same(rebuild(r, "scaled_by_age", "jcvi", NULL)$doses, b1[[r]]$vaccine_schedule$doses), TRUE))
message("2. scaled_by_age x jcvi in the 2020 population is B1")

programmes <- data.frame(
  scenario_id = c("C1", "A2_central", "C5", "C7", "C9", "C2", "C3", "C6", "C8", "C10"),
  supply = rep(c("observed", "scaled_total", "scaled_by_age", "scaled_by_age_even", "scaled_total_plus30"), 2),
  allocation = rep(c("jcvi", "younger_first"), each = 5))

runs <- lapply(setNames(seq_len(nrow(programmes)), programmes$scenario_id), function(i) {
  p <- programmes[i, ]
  lapply(setNames(regions, regions), function(r) {
    doses <- observed[[r]]$doses
    scaled <- scale_supply(doses, p$supply, population[[r]], sircovid:::sircovid_population(r))
    list(supply = pool_supply(scaled, p$supply, doses),
         doses = rebuild(r, p$supply, p$allocation, population[[r]])$doses)
  })
})
for (r in regions) {
  age_scaled <- colSums(by_age[[r]]$doses, dims = 1L)
  c5 <- runs$C5[[r]]$supply
  c7 <- runs$C7[[r]]$supply
  stopifnot(same(c5$primary, colSums(age_scaled[-3, ])), same(c5$boosters, age_scaled[3, ]),
            sum(c5$primary) == sum(c7$primary), sum(c5$boosters) == sum(c7$boosters),
            min(unlist(c7)) >= 0)
}
message("2. C5 supplies A2_scaled_by_age's doses every day; C7 supplies the same regional totals")

## 3. Tables
supply_table <- do.call(rbind, lapply(programmes$scenario_id, function(id) {
  d <- do.call(rbind, lapply(regions, function(r) {
    x <- runs[[id]][[r]]
    data.frame(region = r, dose = c("doses 1 and 2", "booster"),
               observed_2020 = c(sum(observed[[r]]$doses[, 1:2, ]), sum(observed[[r]]$doses[, 3, ])),
               supplied = c(sum(x$supply$primary), sum(x$supply$boosters)),
               given = c(sum(x$doses[, 1:2, ]), sum(x$doses[, 3, ])))
  }))
  england <- aggregate(cbind(observed_2020, supplied, given) ~ dose, d, sum)
  d <- rbind(data.frame(region = "england", england), d)
  data.frame(programmes[programmes$scenario_id == id, ], d, row.names = NULL)
}))
## Sharing a day's doses between ages rounds, so a few doses either way
supply_table$unused <- supply_table$supplied - supply_table$given
stopifnot(supply_table$unused > -1e-4 * supply_table$supplied)
supply_table$supplied_vs_2020_pct <- round(100 * (supply_table$supplied / supply_table$observed_2020 - 1), 1)
supply_table$given_vs_2020_pct <- round(100 * (supply_table$given / supply_table$observed_2020 - 1), 1)
write.csv(supply_table, "handoff/vaccine_supply_by_region.csv", row.names = FALSE)

age_groups <- c("0-29", "30-49", "50-59", "60-69", "70-79", "80+")
group <- factor(rep(age_groups, c(6, 4, 2, 2, 2, 1)), age_groups)
dates <- as.Date("2019-12-31") + observed[[1]]$date + seq_len(dim(observed[[1]]$doses)[3]) - 1
## A1 (the real rollout) and B1 (the queue in 2020) are references: 2020 population
population_2020 <- lapply(setNames(regions, regions), function(r) sircovid:::sircovid_population(r))
first_doses <- function(id, r) {
  d <- switch(id, A1 = observed[[r]]$doses, B1 = b1[[r]]$vaccine_schedule$doses, runs[[id]][[r]]$doses)
  d[1:17, 1, ]
}
population_of <- function(id) if (id %in% c("A1", "B1")) population_2020 else population
coverage <- do.call(rbind, lapply(c("A1", "C1", "A2_central", "C5", "C7", "C9"), function(id)
  do.call(rbind, lapply(c("2021-01-31", "2021-02-28", "2021-05-31", date_end), function(d) {
    people <- rowSums(sapply(regions, function(r) population_of(id)[[r]]))
    first <- rowSums(sapply(regions, function(r)
      rowSums(first_doses(id, r)[, dates <= as.Date(d)])))
    data.frame(scenario_id = id, date = d, age_group = age_groups,
               first_dose_coverage_pct = round(100 * as.numeric(tapply(first, group, sum) / tapply(people, group, sum)), 1))
  }))))
write.csv(coverage, "handoff/vaccine_early_coverage.csv", row.names = FALSE)
message("3. Tables written to handoff/")
print(supply_table[supply_table$region == "england", -(2:4)], row.names = FALSE)
print(reshape(coverage, idvar = c("date", "age_group"), timevar = "scenario_id", direction = "wide"), row.names = FALSE)

## 4. Under-20s. Willing = the uptake ceiling x population. Start, half and finish
## are the days first doses reach 1%, 50% and 99% of the willing (NA: never).
## "Before the real start" counts doses given before the real rollout's 1% day.
## "Brought forward" is the largest lead over the real rollout in cumulative
## coverage, as people in the scenario's population
under20 <- function(id, regions_used, band) {
  sum_of <- function(f) Reduce(`+`, lapply(regions_used, f))
  one <- function(i) {
    n <- sum_of(function(r) population_of(i)[[r]][band])
    list(people = n, cumulative = cumsum(sum_of(function(r) first_doses(i, r)[band, ])),
         willing = sum_of(function(r) population_of(i)[[r]][band] * uptake[[r]]$uptake[band]))
  }
  x <- one(id)
  real <- one("A1")
  day <- function(z, q) which(z$cumulative >= q * z$willing)[1]
  lead <- x$cumulative / x$people - real$cumulative / real$people
  before <- day(real, 0.01) - 1
  data.frame(start = dates[day(x, 0.01)], half = dates[day(x, 0.5)], finish = dates[day(x, 0.99)],
             start_days_before_real = day(real, 0.01) - day(x, 0.01),
             half_days_before_real = day(real, 0.5) - day(x, 0.5),
             first_doses_total = x$cumulative[length(dates)],
             first_doses_before_real_start = x$cumulative[before],
             first_doses_brought_forward = round(max(lead, 0) * x$people),
             largest_lead_date = if (max(lead) > 0.001) dates[which.max(lead)] else as.Date(NA),
             final_coverage_pct = round(100 * x$cumulative[length(dates)] / x$people, 1))
}
timing <- do.call(rbind, lapply(c("A1", "B1", "C1", "A2_central", "C3", "C5", "C6", "C9", "C10"), function(id)
  do.call(rbind, lapply(c("england", regions), function(r)
    do.call(rbind, lapply(c("10-14" = 3, "15-19" = 4), function(band)
      data.frame(scenario_id = id, region = r, age_group = c("10-14", "15-19")[band - 2],
                 under20(id, if (r == "england") regions else r, band), row.names = NULL)))))))
write.csv(timing, "handoff/vaccine_under20_timing.csv", row.names = FALSE)
message("4. Under-20s timing written to handoff/")
england <- timing[timing$region == "england", -2]
print(england[order(england$age_group), ], row.names = FALSE)
