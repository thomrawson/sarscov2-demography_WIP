## Prototype only (not committed): D-001 part 2 options for south_west 2020 (B1 = observed supply x JCVI queue)
region <- "south_west"
b <- readRDS("draft/02_parameters/20261214-140158-f1885463/parameters_base.rds")[[region]]
obs <- b$vaccine_schedule; pop <- sircovid:::sircovid_population(region); pop19 <- c(pop, 0, 0)
x <- read.csv("archive/01_parsed_data/20260330-172646-09983f8a/outputs/data_vaccination.csv")
x <- x[x$region == region & !is.na(x$age_band_min) & x$date <= "2022-02-24", ]
x$age_band_min[x$age_band_min == 16] <- 15
d1 <- tapply(x$first_dose, factor(x$age_band_min, seq(0, 80, 5)), sum, na.rm = TRUE)
d2 <- tapply(x$second_dose, factor(x$age_band_min, seq(0, 80, 5)), sum, na.rm = TRUE)
cov1 <- pmin(d1 / pop, 1); cov2 <- pmin(d2 / pop, 1)
cat("capped bands (dose1):", names(d1)[d1 / pop > 1], "| (dose2):", names(d2)[d2 / pop > 1], "\n")
elig <- sircovid::vaccine_eligibility(b$vaccine_eligibility_min_age)
daily <- colSums(obs$doses, dims = 1L); booster <- daily[3, ]; daily12 <- colSums(daily[-3, ], dims = 1L)
queue <- function(uptake1, uptake2 = NULL) {
  pp1 <- round(sircovid::vaccine_priority_proportion(uptake = uptake1 * elig) * pop19)
  if (is.null(uptake2)) return(sircovid::vaccine_schedule_future(obs$date, daily12, 77, pp1, booster_daily_doses_value = booster))
  ## (b): sircovid's own body, but with a separate dose-2 target layer
  pp2 <- round(sircovid::vaccine_priority_proportion(uptake = uptake2 * elig) * pop19)
  n_days <- max(length(daily12), length(booster)); ng <- nrow(pp1); npg <- ncol(pp1)
  mat <- array(0, c(ng, npg, 3, n_days)); left <- array(c(pp1, pp2, pp1), c(ng, npg, 3))
  tt <- cbind(matrix(0, 3, 0), matrix(0, 3, n_days))
  mat <- sircovid:::vaccination_schedule_exec(tt, daily12, left, mat, 77, 0L, 1:2)
  mat <- sircovid:::vaccination_schedule_exec(tt, booster, round(left * rep(1L, 19)), mat, Inf, 0L, 3)
  sircovid::vaccine_schedule(obs$date, apply(mat, c(1, 3, 4), sum), 3L)
}
by <- function(s) apply(s$doses, c(1, 2), sum)
u_old <- c(b$vaccine_uptake[, 1])
sch <- list(observed = obs, part1_only = queue(u_old), a_dose1_ceiling = queue(c(cov1, 0, 0)), b_dose1_dose2 = queue(c(cov1, 0, 0), c(cov2, 0, 0)))
tot <- t(sapply(sch, function(s) round(colSums(by(s)) / 1e3, 1))); colnames(tot) <- c("dose1", "dose2", "booster")
cat("\nTotals, thousands (south_west):\n"); print(tot)
cat("\nDose-1 / dose-2 coverage % by band (15-19 ... 80+):\n")
for (n in names(sch)) { o <- by(sch[[n]]); cat(sprintf("%-16s d1:", n), round(100 * o[4:17, 1] / pop[4:17]), "\n", sprintf("%-16s d2:", ""), round(100 * o[4:17, 2] / pop[4:17]), "\n") }
cat("care-home rows (d1,d2,booster):", by(sch$part1_only)[18:19, ], "\n")
s <- sch$b_dose1_dose2; deliv <- cumsum(apply(s$doses[, 1:2, ], 3, sum)); cat("dims:", dim(s$doses), "\n"); supp <- cumsum(daily12)
days <- c(seq(30, length(supp), 30), length(supp))
cat("\nOption (b): cumulative supply minus delivered doses 1+2 (thousands) by day:\n"); print(rbind(day = days, unused = round((supp - deliv[seq_along(supp)])[days] / 1e3)))
y <- apply(s$doses[4:6, 1, ], 2, sum); cat("first day 15-29 get dose 1 in queue:", which(y > 0)[1], "| observed:", which(apply(obs$doses[4:6, 1, ], 2, sum) > 0)[1], "| last observed supply day with >0 doses:", max(which(daily12 > 0)), "of", length(daily12), "\n")
cat("15-29 dose-1 target (b) vs delivered (thousands):", round(sum(round(sircovid::vaccine_priority_proportion(uptake = c(cov1,0,0) * elig) * pop19)[4:6, ]) / 1e3), round(sum(s$doses[4:6, 1, ]) / 1e3), "\n")
ages <- c("0-4","5-9","10-14","15-19","20-24","25-29","30-34","35-39","40-44","45-49","50-54","55-59","60-64","65-69","70-74","75-79","80+")
desc <- c(observed = "observed schedule (A1)", part1_only = "queue, D-001 part 1 only (fixed 80/90/95% ceilings)",
          a_dose1_ceiling = "PROTOTYPE (a): dose-1 ceilings = observed dose-1 coverage; dose 2 follows dose 1 (sircovid as is)",
          b_dose1_dose2 = "PROTOTYPE (b): separate dose-1 and dose-2 ceilings (needs a copy of vaccine_schedule_future)")
out <- do.call(rbind, lapply(names(sch), function(n) { o <- by(sch[[n]]); do.call(rbind, lapply(1:2, function(k)
  data.frame(option = n, description = desc[[n]], region = region, dose = k, age_band = ages, population_2020 = pop,
             doses = o[1:17, k], coverage = round(o[1:17, k] / pop, 4)))) }))
write.csv(out, "handoff/D001_part2_options_south_west_prototype.csv", row.names = FALSE)
cat("written", nrow(out), "rows\n")
