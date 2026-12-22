## Checks on moving ages 5-14 to the end of the younger_first order (decision of
## 2026-12-22): compares the schedule code before (a git commit) and after, for every
## scenario in scenarios.csv. No simulation. Usage, from the repo root:
##   Rscript analysis/check_younger_first_order.R
## 1. Schedules of every other allocation are identical
## 2. The younger_first scenarios have the same doses supplied each day
## 3. handoff/younger_first_before_after_timing.csv: first doses at ages 10-14
##    handoff/younger_first_before_after_coverage.csv: final coverage by age

suppressMessages(library(sircovid))
commit_before <- "b440d8d"
before <- new.env()
eval(parse(text = system2("git", c("show", paste0(commit_before, ":src/02_parameters/R/schedule.R")), stdout = TRUE)), before)
after <- new.env()
source("src/02_parameters/R/schedule.R", local = after)
code <- list(before = before, after = after)

runs_dir <- "draft/10_booster_feasibility/20261222-121544-61850bb6/runs"
registry <- read.csv("scenarios.csv", stringsAsFactors = FALSE)
base_of <- function(id) readRDS(file.path(runs_dir, id, "parameters_base.rds"))
vaccination <- read.csv(file.path("draft/02_parameters",
                                  tail(sort(list.files("draft/02_parameters")), 1), "data_vaccination.csv"))
vaccination$date <- as.Date(vaccination$date)
observed <- lapply(base_of("A1"), `[[`, "vaccine_schedule")
regions <- names(observed)
dates <- as.Date("2019-12-31") + observed[[1]]$date + seq_len(dim(observed[[1]]$doses)[3]) - 1
uptake <- lapply(setNames(regions, regions), function(r)
  suppressMessages(after$observed_dose1_uptake(vaccination, r, "2022-02-24")))
population_2020 <- lapply(setNames(regions, regions), function(r) sircovid:::sircovid_population(r))

## One stored run gives each population used in the registry
population_key <- paste(registry$population_assumptions, registry$population_year)
populations <- lapply(split(registry$scenario_id, population_key), function(ids) {
  b <- base_of(intersect(ids, list.files(runs_dir))[1])
  lapply(b, `[[`, "population")
})
schedule <- function(version, i, r) {
  s <- registry[i, ]
  code[[version]]$build_schedule(observed[[r]], s$vaccine_supply, s$vaccine_allocation, r,
                                 populations[[population_key[i]]][[r]], uptake[[r]]$uptake,
                                 uptake[[r]]$booster_proportion, 5, 77)
}
supply <- function(version, i, r) {
  s <- registry[i, ]
  n <- populations[[population_key[i]]][[r]]
  if (is.null(n)) n <- population_2020[[r]]
  d <- code[[version]]$scale_supply(observed[[r]]$doses, s$vaccine_supply, n, population_2020[[r]])
  code[[version]]$pool_supply(d, s$vaccine_supply, observed[[r]]$doses)
}

## 1 and 2
others <- which(registry$vaccine_allocation != "younger_first")
combinations <- others[!duplicated(paste(population_key, registry$vaccine_supply, registry$vaccine_allocation)[others])]
stopifnot(vapply(combinations, function(i) all(vapply(regions, function(r)
  identical(schedule("before", i, r), schedule("after", i, r)), TRUE)), TRUE))
message("1. Identical before and after: all ", length(others), " scenarios without the younger_first order (",
        length(combinations), " distinct population x supply x allocation)")

younger <- which(registry$vaccine_allocation == "younger_first")
built <- lapply(setNames(younger, registry$scenario_id[younger]), function(i)
  lapply(setNames(names(code), names(code)), function(v)
    lapply(setNames(regions, regions), function(r) schedule(v, i, r)$doses)))
stopifnot(vapply(younger, function(i) all(vapply(regions, function(r)
  identical(supply("before", i, r), supply("after", i, r)), TRUE)), TRUE))
message("2. Same doses supplied every day, in every region: ", paste(names(built), collapse = ", "))

## 3
people_of <- function(id) {
  p <- populations[[population_key[registry$scenario_id == id]]]
  if (is.null(p[[1]])) population_2020 else p
}
england <- function(x) Reduce(`+`, x[regions])
real <- cumsum(england(lapply(observed, function(s) s$doses[3, 1, ])))
real_willing <- sum(sapply(regions, function(r) population_2020[[r]][3] * uptake[[r]]$uptake[3]))
real_start <- which(real >= 0.01 * real_willing)[1]
each <- function(f) do.call(rbind, lapply(names(built), function(id)
  do.call(rbind, lapply(names(code), function(v) data.frame(scenario_id = id, version = v, f(id, built[[id]][[v]]))))))
timing <- each(function(id, d) {
  first <- cumsum(england(lapply(d, function(x) x[3, 1, ])))
  willing <- sum(sapply(regions, function(r) people_of(id)[[r]][3] * uptake[[r]]$uptake[3]))
  day <- function(q) dates[which(first >= q * willing)[1]]
  data.frame(start = day(0.01), half = day(0.5), finish = day(0.99), first_doses_total = tail(first, 1),
             first_doses_before_real_start = first[real_start - 1],
             doses_1_2_given = sum(sapply(d, function(x) sum(x[, 1:2, ]))),
             boosters_given = sum(sapply(d, function(x) sum(x[, 3, ]))))
})
coverage <- each(function(id, d) {
  n <- england(people_of(id))
  given <- england(lapply(d, function(x) apply(x[1:17, , ], 1:2, sum)))
  data.frame(age_group = c(paste0(seq(0, 75, 5), "-", seq(4, 79, 5)), "80+"),
             first_dose_pct = round(100 * given[, 1] / n, 1), second_dose_pct = round(100 * given[, 2] / n, 1),
             booster_pct = round(100 * given[, 3] / n, 1))
})
write.csv(timing, "handoff/younger_first_before_after_timing.csv", row.names = FALSE)
write.csv(coverage, "handoff/younger_first_before_after_coverage.csv", row.names = FALSE)
message("3. Tables written to handoff/; real rollout at 10-14 starts ", dates[real_start])
options(width = 200)
print(timing, row.names = FALSE)
for (dose in c("first_dose_pct", "booster_pct")) {
  message(dose)
  print(tapply(coverage[[dose]], list(factor(coverage$age_group, unique(coverage$age_group)),
                                      paste(factor(coverage$scenario_id, names(built)), coverage$version)), sum))
}
