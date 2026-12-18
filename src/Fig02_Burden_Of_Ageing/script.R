## Figure 2: ageing raises severe burden far beyond population growth.
##
## A) Ageing ratio, in total and per 100,000 (admissions, hospital deaths, all
##    deaths)
## B) Excess by age group
## C) Peak general and ICU beds
## D) Simulated excess against the static age-standardised benchmark (B5)
## E) Ageing ratio at 2027, 2037 and 2047
##
## Every contrast is against B1: the 2020 population under the same allocation
## rule (D-004, same-rule headline). The comparison with A1 (observed 2020
## rollout) is in the caption.
##
## PROPOSED CAPTION (numbers in [ ] come from fig2_values.csv; recheck them if
## 07 or 08 is re-run)
## Figure 2: An older population raises the burden of severe disease far beyond
## population growth. Simulated COVID-19 burden in England up to 24 February
## 2022 in the 2047 central population projection, compared with the 2020
## population under the same vaccine allocation rule. (A) Ratio of cumulative
## outcomes in 2047 to those in 2020, in total (filled) and per 100,000
## population (open). The dashed line marks population growth
## [1.14]. (B) Additional hospital admissions and deaths in 2047, by age group;
## the grey band marks ages 75 and over. (C) Peak number of general and
## intensive care (ICU) beds occupied; paired within simulations, the 2047 peak
## is [1.42 (1.14-1.76)] times the 2020 peak for general beds and [1.33
## (0.99-1.74)] times for ICU beds. (D) Additional admissions and deaths in
## the simulations, compared with the number expected if each age group's
## per-person rates stayed at their 2020 values and only the population changed.
## (E) As (A), for the totals in the 2027, 2037 and 2047 projections. Points and
## bars show means, and error bars and ribbons 95% intervals, across 2,000
## paired simulations. Deaths are in any setting unless stated. The model
## assumes no limit on hospital capacity. Compared instead with the 2020
## population under the vaccine rollout that took place, admissions are
## [43.6% (37.4-49.9)] higher and deaths in any setting [59.9% (48.0-72.7)]
## higher in 2047.

REF <- "B1"
SCENARIO <- "A2_central"
horizons <- c(A3_2027 = 2027, A3_2037 = 2037, A2_central = 2047)

lancet_cols <- ggsci::pal_lancet("lanonc")(8)
col_2020 <- "#1b9e77" # as Fig. 1
col_2047 <- "#d95f02"

outcome_labels <- c(admissions = "Hospital admissions",
                    hospital_deaths = "Deaths in hospital",
                    all_deaths = "Deaths, any setting")
## Teal and purple as in Fig. 1D; the hospital subset of deaths is a lighter
## purple
outcome_cols <- setNames(c(lancet_cols[4], "#c3a0cd", lancet_cols[5]),
                         unname(outcome_labels))
age_levels <- c("0-4", "5-9", "10-14", "15-19", "20-24", "25-29", "30-34",
                "35-39", "40-44", "45-49", "50-54", "55-59", "60-64", "65-69",
                "70-74", "75-79", "80+")

## As Fig. 1
my_theme <- theme_minimal(base_size = 14) +
  theme(
    plot.title = element_text(size = 16, face = "bold", margin = margin(b = 6)),
    axis.title = element_text(size = 14),
    axis.text = element_text(size = 12),
    axis.title.y = element_text(size = 16),
    axis.text.y = element_text(size = 14),
    legend.title = element_blank(),
    legend.text = element_text(size = 13),
    panel.grid.minor = element_blank(),
    panel.grid.major.x = element_blank(),
    panel.grid.major.y = element_line(color = "gray90"),
    plot.title.position = "plot",
    plot.margin = margin(t = 8, r = 12, b = 8, l = 8))

## -------------------------------------------------------------------- inputs
est <- c("mean", "cri_lower", "cri_upper")
s <- read.csv("scenario_summaries.csv", stringsAsFactors = FALSE)
s <- s[s$region == "england" & s$period == "total", ]
## Contrasts against REF only, plus each scenario's own values (no reference)
pick <- function(ids, measures, outcomes, ages = "all", ref = REF) {
  in_ref <- if (is.na(ref)) is.na(s$reference_id) | s$reference_id == "" else
    s$reference_id %in% ref
  x <- s[s$scenario_id %in% ids & s$measure %in% measures &
           s$outcome %in% outcomes & s$age_group %in% ages & in_ref, ]
  want <- length(ids) * length(measures) * length(outcomes) * length(ages)
  if (nrow(x) != want || anyNA(x[est])) {
    stop("Expected ", want, " rows, found ", nrow(x))
  }
  x[c("scenario_id", "reference_id", "age_group", "outcome", "measure", est)]
}
label_outcome <- function(x) {
  factor(outcome_labels[x], levels = unname(outcome_labels))
}

## Population growth by horizon: total ratio over per-person ratio. Exact,
## because the two differ only by the ratio of the populations.
growth <- vapply(names(horizons), function(id) {
  x <- pick(id, c("ratio", "ratio_per_100k"), "all_deaths")
  x$mean[x$measure == "ratio"] / x$mean[x$measure == "ratio_per_100k"]
}, numeric(1))

## ---------------------------------------------------------- A: ageing ratios
a <- pick(SCENARIO, c("ratio", "ratio_per_100k"), names(outcome_labels))
a$label <- factor(outcome_labels[a$outcome], levels = rev(outcome_labels))
a$type <- factor(ifelse(a$measure == "ratio", "Total", "Per 100,000"),
                 levels = c("Total", "Per 100,000"))
a$y <- as.numeric(a$label) + ifelse(a$type == "Total", 0.17, -0.17)
a$text <- sprintf("%.2f (%.2f-%.2f)", a$mean, a$cri_lower, a$cri_upper)

pA <- ggplot(a, aes(mean, y, colour = label)) +
  geom_vline(xintercept = 1, colour = "black", linewidth = 0.4) +
  geom_vline(xintercept = growth[[SCENARIO]], colour = "grey40",
             linetype = "dashed", linewidth = 0.5) +
  annotate("text", x = growth[[SCENARIO]], y = 3.62, hjust = -0.04,
           label = sprintf("Population growth (%.2f)", growth[[SCENARIO]]),
           size = 4.2, colour = "grey30") +
  geom_errorbar(aes(xmin = cri_lower, xmax = cri_upper), width = 0.12,
                linewidth = 0.8, orientation = "y") +
  geom_point(aes(shape = type), size = 3.6, fill = "white", stroke = 1.3) +
  geom_text(aes(x = 1.84, label = text), hjust = 0, size = 4.3,
            colour = "grey15") +
  scale_colour_manual(values = outcome_cols, guide = "none") +
  scale_shape_manual(values = c(Total = 19, `Per 100,000` = 21)) +
  scale_x_continuous(breaks = seq(1, 1.8, 0.2), limits = c(0.98, 2.13)) +
  scale_y_continuous(breaks = 1:3, labels = levels(a$label),
                     limits = c(0.3, 3.72)) +
  labs(title = "A)   Burden in 2047 relative to 2020", x = "Ratio, 2047 to 2020",
       y = NULL) +
  my_theme +
  theme(panel.grid.major.y = element_blank(),
        panel.grid.major.x = element_line(color = "gray90"),
        legend.position = c(0.27, 0.01), legend.justification = c(0, 0),
        legend.direction = "horizontal")

## ----------------------------------------------------------- B: excess by age
b <- pick(SCENARIO, "difference", c("admissions", "all_deaths"), age_levels)
b$age_group <- factor(b$age_group, levels = age_levels)
b$label <- label_outcome(b$outcome)
dodge <- position_dodge(width = 0.8)

pB <- ggplot(b, aes(age_group, mean / 1e3, fill = label)) +
  scale_x_discrete(expand = c(0, 0)) +
  annotate("rect", xmin = 15.5, xmax = Inf, ymin = -Inf, ymax = Inf,
           fill = "grey50", alpha = 0.13) +
  geom_col(position = dodge, width = 0.8) +
  geom_errorbar(aes(ymin = cri_lower / 1e3, ymax = cri_upper / 1e3),
                position = dodge, width = 0.3, linewidth = 0.5,
                colour = "grey20") +
  geom_hline(yintercept = 0, colour = "black", linewidth = 0.4) +
  scale_fill_manual(values = outcome_cols) +
  scale_y_continuous(breaks = seq(0, 125, 25),
                     expand = expansion(mult = c(0.02, 0.05))) +
  labs(title = "B)   Additional burden in 2047 by age", x = "Age group",
       y = "Excess (thousands)") +
  my_theme +
  theme(axis.text.x = element_text(angle = 45, hjust = 1),
        legend.position = c(0.02, 0.98), legend.justification = c(0, 1))

## ------------------------------------------------------------- C: peak beds
pk <- pick(c(REF, SCENARIO), "value", c("peak_general", "peak_icu"), ref = NA)
pk$population <- factor(ifelse(pk$scenario_id == REF, "2020", "2047"))
pk$bed <- factor(pk$outcome, levels = c("peak_general", "peak_icu"),
                 labels = c("General", "ICU"))

pC <- ggplot(pk, aes(population, mean / 1e3, fill = population)) +
  geom_col(width = 0.72) +
  geom_errorbar(aes(ymin = cri_lower / 1e3, ymax = cri_upper / 1e3),
                width = 0.16, linewidth = 0.6, colour = "grey20") +
  facet_wrap(~bed, scales = "free_y") +
  scale_fill_manual(values = c(`2020` = col_2020, `2047` = col_2047),
                    guide = "none") +
  scale_y_continuous(expand = expansion(mult = c(0, 0.06))) +
  labs(title = "C)   Peak hospital beds occupied", x = "Population",
       y = "Beds (thousands)") +
  my_theme +
  theme(strip.text = element_text(size = 14),
        panel.spacing.x = unit(1.4, "lines"))

## ------------------------------------------------------- D: static benchmark
h <- read.csv("headline_static_benchmark.csv", stringsAsFactors = FALSE)
d <- h[h$region == "england" & h$age_group == "all" & h$period == "total" &
         h$scenario_id == SCENARIO & h$reference_id == REF &
         h$outcome %in% c("admissions", "all_deaths") &
         h$measure %in% c("static_excess", "simulated_excess"), ]
stopifnot(nrow(d) == 4, !anyNA(d[est]))
## 07 and 08 must agree on the simulated excess, or they read different runs
chk <- merge(d[d$measure == "simulated_excess", c("outcome", "mean")],
             pick(SCENARIO, "difference", c("admissions", "all_deaths")),
             by = "outcome")
stopifnot(isTRUE(all.equal(chk$mean.x, chk$mean.y)))
d$label <- label_outcome(d$outcome)
d$source <- factor(d$measure, levels = c("static_excess", "simulated_excess"),
                   labels = c("Expected from population change", "Simulated"))

pD <- ggplot(d, aes(label, mean / 1e3, fill = label, alpha = source)) +
  geom_col(position = position_dodge(0.76), width = 0.7) +
  geom_errorbar(aes(ymin = cri_lower / 1e3, ymax = cri_upper / 1e3,
                    group = source), position = position_dodge(0.76), alpha = 1,
                width = 0.16, linewidth = 0.6, colour = "grey20") +
  scale_fill_manual(values = outcome_cols, guide = "none") +
  scale_alpha_manual(values = c(0.4, 1),
                     guide = guide_legend(override.aes = list(fill = "grey35"))) +
  scale_y_continuous(expand = expansion(mult = c(0, 0.22))) +
  labs(title = "D)   Simulated against expected excess", x = NULL,
       y = "Excess (thousands)") +
  my_theme +
  theme(axis.text.x = element_text(size = 13),
        legend.position = c(1, 1), legend.justification = c(1, 1))

## -------------------------------------------------------------- E: horizons
e <- pick(names(horizons), "ratio", c("admissions", "all_deaths"))
e$year <- horizons[e$scenario_id]
start <- e[e$year == 2047, ]
start$year <- 2020
start[est] <- 1 # the reference itself
e <- rbind(e, start)
e$label <- label_outcome(e$outcome)
pop <- data.frame(year = c(2020, horizons), mean = c(1, growth))

pE <- ggplot(e, aes(year, mean)) +
  geom_ribbon(aes(ymin = cri_lower, ymax = cri_upper, fill = label),
              alpha = 0.18) +
  geom_line(data = pop, linetype = "dashed", colour = "grey40",
            linewidth = 0.7) +
  geom_line(aes(colour = label), linewidth = 0.9) +
  geom_point(aes(colour = label), size = 2.6) +
  annotate("text", x = 2047, y = growth[[SCENARIO]] - 0.085, hjust = 1,
           label = "Population growth", size = 4.2, colour = "grey30") +
  scale_colour_manual(values = outcome_cols) +
  scale_fill_manual(values = outcome_cols) +
  scale_x_continuous(breaks = c(2020, unname(horizons)),
                     expand = expansion(mult = c(0.04, 0.07))) +
  labs(title = "E)   Burden as the population ages", x = "Population year",
       y = "Ratio to 2020") +
  my_theme +
  theme(legend.position = c(0.02, 0.98), legend.justification = c(0, 1))

## ------------------------------------------------------------------- values
## Everything plotted, plus the A1 comparison the caption quotes
vals <- rbind(
  cbind(panel = "A", a[c("scenario_id", "reference_id", "age_group", "outcome", "measure", est)]),
  cbind(panel = "B", b[c("scenario_id", "reference_id", "age_group", "outcome", "measure", est)]),
  cbind(panel = "C", pk[c("scenario_id", "reference_id", "age_group", "outcome", "measure", est)]),
  cbind(panel = "D", d[c("scenario_id", "reference_id", "age_group", "outcome", "measure", est)]),
  cbind(panel = "E", pick(names(horizons), "ratio", c("admissions", "all_deaths"))),
  cbind(panel = "caption", pick(SCENARIO, "pct_change", names(outcome_labels), ref = "A1")),
  cbind(panel = "caption", pick(SCENARIO, "ratio", c("peak_general", "peak_icu"))),
  data.frame(panel = "growth", scenario_id = names(horizons), reference_id = REF,
             age_group = "all", outcome = "population", measure = "ratio",
             mean = growth, cri_lower = NA, cri_upper = NA))
write.csv(vals, "fig2_values.csv", row.names = FALSE)

## ------------------------------------------------------------------- stitch
dir.create("panels", showWarnings = FALSE)
save_panel <- function(name, p, width) {
  ggsave(file.path("panels", paste0(name, ".png")), p, width = width,
         height = 5, dpi = 320, bg = "white")
}
save_panel("Fig2A_ageing_ratios", pA, 7.5)
save_panel("Fig2B_excess_by_age", pB, 8.5)
save_panel("Fig2C_peak_beds", pC, 5.3)
save_panel("Fig2D_static_benchmark", pD, 5.3)
save_panel("Fig2E_horizons", pE, 5.3)

## Each row is wrapped so the long labels in A do not push C to the right
top <- (pA | pB) + plot_layout(widths = c(1, 1.1))
bottom <- (pC | pD | pE) + plot_layout(widths = c(1, 1.05, 1.05))
fig2 <- wrap_elements(full = top) / wrap_elements(full = bottom) &
  theme(plot.background = element_rect(fill = "white", colour = NA),
        plot.margin = margin(0, 0, 0, 0))
ggsave("Fig2.png", fig2, width = 16, height = 11, dpi = 300)
ggsave("Fig2.pdf", fig2, width = 16, height = 11)
