## ===================================================================
## E3 deflated by Flu Watch attack rates - DESK CALCULATION, no runs.
## Severity overrides do not change transmission, so the production
## per-draw infections are reused and reweighted, exactly as the
## flat-75+ sizing did. Validated below against E3's actual runs.
## ===================================================================
source("src/02_parameters/R/severity_profiles.R")
D <- "draft/07_contrasts/20261220-163433-24869a0f/runs"
ages <- c("0-4", "5-9", "10-14", "15-19", "20-24", "25-29", "30-34", "35-39", "40-44",
          "45-49", "50-54", "55-59", "60-64", "65-69", "70-74", "75-79", "80+")
eng <- function(s, o) {
  x <- readRDS(file.path(D, s, "per_draw_summary.rds"))
  x <- x[x$outcome == o & x$period == "total" & x$age_group %in% ages, ]
  x <- x[x$region != "england", ]
  m <- tapply(x$value, list(x$iteration, factor(x$age_group, ages)), sum)
  stopifnot(!anyNA(m), ncol(m) == 17); m
}
S <- c("A1", "A2_central", "E3_2020", "E3_2047")
inf <- lapply(setNames(S, S), eng, o = "infections")
adm <- lapply(setNames(S, S), eng, o = "admissions")
dth <- lapply(setNames(S, S), eng, o = "all_deaths")

## ---- Flu Watch seroconversion, pasted from the appendix (Tables S4, S5) -----
## Rates per 100 person-seasons in UNVACCINATED individuals, column
## "Influenza A and B"; n is the band's sample that season.
fw <- data.frame(
  season = rep(c("2006/7", "2007/8", "2008/9", "2010/11"), each = 4),
  band   = rep(c("5-15", "16-44", "45-64", "65+"), 4),
  rate   = c(29.61, 21.95, 13.69,  7.69,
             20.98, 16.98, 13.42, 36.36,
             46.25, 31.62, 30.26, 18.52,
             18.73, 34.35, 12.96, 13.35),
  n      = c(30, 107, 144, 21,  24, 182, 181, 10,
             22, 114, 176, 29,  26, 116, 182, 19))
## 2009 and 2009/10 (pandemic waves) are excluded: Matias' rates are seasonal.
wmean <- function(seasons) {
  z <- fw[fw$season %in% seasons, ]
  vapply(split(z, z$band), function(b) sum(b$rate * b$n) / sum(b$n), 1)[c("5-15", "16-44", "45-64", "65+")]
}
ar_pre <- wmean(c("2006/7", "2007/8", "2008/9"))          # primary
ar_all <- wmean(c("2006/7", "2007/8", "2008/9", "2010/11")) # variant
cat("Flu Watch attack rate per 100 person-seasons, sample-size-weighted\n")
print(round(rbind(`3 pre-pandemic seasons` = ar_pre, `+ 2010/11` = ar_all), 2))

## ---- map Flu Watch bands onto the 17 model bands ---------------------------
## 15-19 straddles 5-15 and 16-44: one of its five years (age 15) is in 5-15,
## so it takes 0.2 x the 5-15 rate + 0.8 x the 16-44 rate. severity_profiles.R
## blends the same group 3/5-2/5 for Matias, whose band is 5-17, not 5-15.
## 0-4 has NO Flu Watch data (no serology below age 5) and is filled explicitly.
to17 <- function(ar, under5) {
  c(under5 * ar[["5-15"]], ar[["5-15"]], ar[["5-15"]],
    0.2 * ar[["5-15"]] + 0.8 * ar[["16-44"]],
    rep(ar[["16-44"]], 5), rep(ar[["45-64"]], 4), rep(ar[["65+"]], 4))
}

## ---- multipliers ------------------------------------------------------------
## As built: shape = share(Matias rate) / share(COVID admissions per infection),
## rescaled so total 2020 admissions are unchanged. Deflated: the same, with the
## Matias rate divided by the attack rate first.
mult <- function(rate) {
  shape <- (rate / sum(rate)) / (severity_covid_admissions_per_infection /
                                   sum(severity_covid_admissions_per_infection))
  w <- severity_covid_admissions
  shape * (sum(w) / sum(w * shape))
}
variants <- list(
  `E3 as built`            = mult(severity_flu_hosp_rate),
  `deflated, 0-4 = 5-15`   = mult(severity_flu_hosp_rate / to17(ar_pre, 1.0)),
  `deflated, 0-4 = 1.5x`   = mult(severity_flu_hosp_rate / to17(ar_pre, 1.5)),
  `deflated, 0-4 = 0.5x`   = mult(severity_flu_hosp_rate / to17(ar_pre, 0.5)),
  `deflated, +2010/11`     = mult(severity_flu_hosp_rate / to17(ar_all, 1.0)))

## ---- reweight the production infections --------------------------------------
reweight <- function(m, s) t(t(inf[[s]]) * (severity_covid_admissions_per_infection * m))
ratio <- function(m, out = "adm") {
  if (out == "adm") {
    r <- rowSums(reweight(m, "A2_central")) / rowSums(reweight(m, "A1"))
  } else {
    ## deaths follow the fitted pathway, so the same multiplier scales the
    ## model's own realised deaths per infection by age (A1, England)
    dpi <- colSums(dth$A1) / colSums(inf$A1)
    f <- function(s) rowSums(t(t(inf[[s]]) * (dpi * m)))
    r <- f("A2_central") / f("A1")
  }
  c(mean = mean(r), lo = unname(quantile(r, .025)), hi = unname(quantile(r, .975)))
}
covid <- list(adm = rowSums(adm$A2_central) / rowSums(adm$A1),
              dth = rowSums(dth$A2_central) / rowSums(dth$A1))
e3act <- list(adm = rowSums(adm$E3_2047) / rowSums(adm$E3_2020),
              dth = rowSums(dth$E3_2047) / rowSums(dth$E3_2020))
out <- do.call(rbind, lapply(names(variants), function(n) {
  a <- ratio(variants[[n]], "adm"); d <- ratio(variants[[n]], "dth")
  data.frame(variant = n, adm = a[1], adm_lo = a[2], adm_hi = a[3],
             dth = d[1], dth_lo = d[2], dth_hi = d[3], row.names = NULL)
}))
ref <- data.frame(variant = c("COVID, actual runs", "E3 as built, actual runs"),
                  adm = c(mean(covid$adm), mean(e3act$adm)),
                  adm_lo = c(quantile(covid$adm, .025), quantile(e3act$adm, .025)),
                  adm_hi = c(quantile(covid$adm, .975), quantile(e3act$adm, .975)),
                  dth = c(mean(covid$dth), mean(e3act$dth)),
                  dth_lo = c(quantile(covid$dth, .025), quantile(e3act$dth, .025)),
                  dth_hi = c(quantile(covid$dth, .975), quantile(e3act$dth, .975)), row.names = NULL)
cov_rw <- data.frame(variant = "COVID, reweighted (check)", adm = mean(covid$adm),
                     adm_lo = NA, adm_hi = NA, dth = mean(covid$dth), dth_lo = NA, dth_hi = NA)
res <- rbind(ref, out)
cat("\n== ageing ratios, England, whole period (2,000 paired draws)\n")
print(res, row.names = FALSE, digits = 3)

tab <- data.frame(age_group = ages,
                  matias_rate_per_100k = severity_flu_hosp_rate,
                  flu_watch_attack_rate = round(to17(ar_pre, 1), 2),
                  covid_admissions_per_infection = severity_covid_admissions_per_infection)
for (n in names(variants)) tab[[paste0("mult: ", n)]] <- round(variants[[n]], 4)
write.csv(tab, "handoff/E3_deflated_multipliers.csv", row.names = FALSE)
write.csv(res, "handoff/E3_deflated_ageing_ratios.csv", row.names = FALSE)
cat("\n== multipliers\n"); print(tab[c(1, 2, 3, 5, 6)], row.names = FALSE, digits = 4)
## admissions per infection implied by each curve, and the child share
cat("\n== share of 2020 admissions in the under-20s, and in 75+\n")
for (n in c("E3 as built", "deflated, 0-4 = 5-15")) {
  a <- colSums(reweight(variants[[n]], "A1"))
  cat(sprintf("  %-22s under-20 %.1f%%  75+ %.1f%%\n", n, 100 * sum(a[1:4]) / sum(a), 100 * sum(a[16:17]) / sum(a)))
}
a <- colSums(adm$A1); cat(sprintf("  %-22s under-20 %.1f%%  75+ %.1f%%\n", "COVID (A1 actual)",
                                  100 * sum(a[1:4]) / sum(a), 100 * sum(a[16:17]) / sum(a)))

## ---- paired contrasts: how much of the COVID-E3 gap survives deflation ------
cat("\n== paired, per draw: each variant against COVID and against E3 as built\n")
pr <- function(m, out) {
  if (out == "adm") {
    rowSums(reweight(m, "A2_central")) / rowSums(reweight(m, "A1"))
  } else {
    dpi <- colSums(dth$A1) / colSums(inf$A1)
    f <- function(s) rowSums(t(t(inf[[s]]) * (dpi * m)))
    f("A2_central") / f("A1")
  }
}
gap <- do.call(rbind, lapply(c("adm", "dth"), function(o) {
  base <- pr(variants[["E3 as built"]], o); cov <- covid[[o]]
  do.call(rbind, lapply(names(variants), function(n) {
    v <- pr(variants[[n]], o)
    data.frame(outcome = ifelse(o == "adm", "admissions", "all deaths"), variant = n,
               ageing_ratio = mean(v), gap_vs_covid = mean(cov) - mean(v),
               pct_of_as_built_gap = 100 * (mean(cov) - mean(v)) / (mean(cov) - mean(base)),
               pr_below_covid = mean(v < cov), row.names = NULL) }))
}))
print(gap, row.names = FALSE, digits = 3)
write.csv(gap, "handoff/E3_deflated_gap_vs_covid.csv", row.names = FALSE)
