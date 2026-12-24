## Figure 4: how vaccine supply must grow for an older, larger population
## (D-012, amendment 2).
##
## A) Extra doses needed over time, for each vaccine supply
## B) Infections against deaths in 2047 as supply grows, for two priority orders
## C) Extra infections, admissions and deaths over the 2020 population that remain
##
## The baseline for this figure is C1, the 2020-22 doses in the 2047 population;
## A2_central (doses grown with the population) stays the headline 2047 scenario.
## Panel C is against B1, the 2020 population under the same rule, as in Fig. 2.
## Colour is the vaccine supply in every panel, never the order or the outcome.
##
## C9 and C10 are in SI_table_C9_C10.csv, not in the figure. Describe them by doses
## given (about +23%), not supplied: 17% go unused because everyone willing is
## reached. They show where extra doses stop being used, not the most that
## vaccination could achieve.
##
## CAPTION (numbers in [ ] are in fig4_values.csv, panel "caption"; recheck them if
## 07 is re-run)
## Figure 4: Growing vaccine supply reduces, but does not remove, the extra burden
## of an older population. Simulated epidemics in England's projected 2047
## population, to 24 February 2022, under four levels of vaccine supply: the doses
## given in 2020-22; the same doses increased steadily in line with total population
## growth ([+14%]); and two programmes with [20%] more doses, one increased steadily
## and one following the growth of each age group. (A) Extra doses needed in each
## two-week period, compared with 2020-22. Following the growth of each age group
## requires up to [65%] more doses at the start of the programme. (B) Cumulative
## infections and deaths when people are vaccinated oldest first (circles) or when
## ages 15-49 are vaccinated ahead of ages 50-69 (triangles). Both orders begin with
## health workers, people aged 70 and over and those who are clinically vulnerable,
## and ages 5-14 receive the same doses on the same days in both. Grey lines join
## programmes with steady supply. Points are means. Percentages are doses supplied;
## vaccinating ages 15-49 ahead of ages 50-69 uses up to [3] percentage points fewer,
## because more people are not yet due a booster. (C) Additional infections,
## hospital admissions and deaths in 2047 compared with the 2020 population given the
## 2020-22 doses, both vaccinated oldest first. Bars are means and black lines are
## 95% credible intervals over 2,000 paired simulations. Each interval compares one
## programme with 2020, so overlapping intervals do not mean that two programmes
## perform equally: with [20%] more doses, following each age group averts [2,900]
## more deaths ([800] to [5,200]) than a steady increase. Totals are not adjusted for
## population size, which is [14%] larger in 2047. Deaths are in any setting.

outcomes <- c("infections", "admissions", "all_deaths")
est <- c("mean", "cri_lower", "cri_upper")
## Vaccine supply: scenarios under each order, in order of supply
oldest <- c("C1", "A2_central", "C7", "C5")
younger <- c("C2", "C3", "C8", "C6")
supply_cols <- c("#7A7A7A", "#7DB7E0", "#1F6FB4", "#E08214")

## As Figs 1-3
my_theme <- theme_minimal(base_size = 14) +
  theme(plot.title = element_text(size = 16, face = "bold", margin = margin(b = 6)),
        axis.title = element_text(size = 14), axis.text = element_text(size = 12),
        strip.text = element_text(size = 14), legend.position = "none",
        panel.grid.minor = element_blank(), panel.grid.major = element_line(color = "gray90"),
        plot.title.position = "plot", plot.margin = margin(t = 8, r = 12, b = 8, l = 8))

## -------------------------------------------------------------------- doses
## Planned doses in each region: day x (doses 1 and 2, boosters)
read_doses <- function(id) {
  schedules <- lapply(readRDS(file.path("schedules", paste0(id, ".rds"))), `[[`, "vaccine_schedule")
  stopifnot(length(schedules) == 7, length(unique(vapply(schedules, `[[`, 1, "date"))) == 1)
  list(date = as.Date("2019-12-31") + schedules[[1]]$date,
       regions = lapply(schedules, function(s) {
         daily <- apply(s$doses, 3:2, sum)
         cbind(primary = daily[, 1] + daily[, 2], booster = daily[, 3])
       }))
}
ids <- c("A2_observed", "A2_scaled_by_age", oldest, younger, "C9", "C10")
doses <- lapply(setNames(ids, ids), read_doses)
stopifnot(length(unique(lapply(doses, `[[`, "date"))) == 1,
          length(unique(lapply(doses, function(d) names(d$regions)))) == 1)
england <- function(regions) rowSums(Reduce(`+`, regions))
planned <- lapply(doses, function(d) england(d$regions))
given <- 100 * (vapply(planned, sum, 1) / sum(planned$C1) - 1)
stopifnot(abs(given[["A2_observed"]]) < 0.01)

## Doses supplied. Without a queue the planned doses are the supply. C5 pools the
## supply of A2_scaled_by_age across ages; C7 has as many doses in each region, as a
## constant times the 2020-22 doses (doses 1 and 2 together, boosters separately).
## Their queues leave a few boosters unused in the last weeks, so planned doses
## would understate the supply there.
steady <- Map(function(observed, by_age) sweep(observed, 2, colSums(by_age) / colSums(observed), "*"),
              doses$A2_observed$regions, doses$A2_scaled_by_age$regions)
supply <- list(C1 = planned$A2_observed, A2_central = planned$A2_central,
               C7 = england(steady), C5 = planned$A2_scaled_by_age)[oldest]
period <- (seq_along(planned$C1) - 1) %/% 14
in_periods <- function(x) as.numeric(rowsum(x, period))
## Until boosters start to run out, supply and planned doses are the same
early <- unique(period) < 27
for (id in oldest) {
  stopifnot(max(abs(in_periods(supply[[id]]) / in_periods(planned[[id]]) - 1)[early]) < 0.001)
}
supplied <- 100 * (vapply(supply, sum, 1) / sum(supply$C1) - 1)

supply_labels <- c("2020-22 doses", sprintf("%+.0f%%, steady", supplied[2:3]),
                   sprintf("%+.0f%%, by age group", supplied[4]))
names(supply_cols) <- supply_labels
as_supply <- function(id, order = oldest) factor(supply_labels[match(id, order)], supply_labels)

## ------------------------------------------------------------------ legend
## One key for all panels; drawn, because lines, points and bars do not share one
key <- data.frame(x = c(3.3, 5.3, 7.2, 9.1), label = supply_labels)
supply_key <- ggplot(key, aes(x, 0)) +
  annotate("text", x = 0.9, y = 0, label = "Vaccine supply in 2047:", hjust = 0, size = 5.2, fontface = "bold") +
  geom_point(aes(colour = label), shape = 15, size = 6.5) +
  geom_text(aes(x = x + 0.17, label = label), hjust = 0, size = 5.2) +
  scale_colour_manual(values = supply_cols) +
  scale_x_continuous(limits = c(0.8, 11.2), expand = c(0, 0)) +
  coord_cartesian(clip = "off") + theme_void() + theme(legend.position = "none")

## ---------------------------------------------------------- A: extra doses
starts <- doses$C1$date[1] + 14 * unique(period)
end <- doses$C1$date[1] + length(period)
a <- do.call(rbind, lapply(oldest, function(id) {
  data.frame(id = id, start = starts, extra = 100 * (in_periods(supply[[id]]) / in_periods(supply$C1) - 1))
}))
a_step <- a %>% group_by(id) %>% reframe(date = c(start, end), extra = c(extra, extra[n()]))
a_step$supply <- as_supply(a_step$id)
pA <- ggplot(a_step, aes(date, extra, colour = supply)) +
  geom_step(linewidth = 1.3) +
  scale_colour_manual(values = supply_cols) +
  scale_y_continuous(limits = c(0, 70), labels = function(x) paste0(ifelse(x > 0, "+", ""), x, "%"),
                     expand = expansion(mult = c(0.015, 0.02))) +
  scale_x_date(breaks = as.Date(c("2021-01-01", "2021-04-01", "2021-07-01", "2021-10-01", "2022-01-01")),
               date_labels = "%b\n%Y") +
  labs(x = NULL, y = "Extra doses compared\nwith 2020-22",
       title = "A  Extra vaccine doses in 2047") +
  my_theme + theme(panel.grid.major.x = element_blank())

## ------------------------------------------------- B: infections v. deaths
s <- read.csv("scenario_summaries.csv", stringsAsFactors = FALSE)
s <- s[s$region == "england" & s$period == "total" & s$age_group == "all" & s$measure == "value" &
         s$outcome %in% outcomes & s$scenario_id %in% c("B1", oldest, younger, "C9", "C10"), ]
stopifnot(nrow(s) == 33)
value <- function(id, outcome) s$mean[match(paste(id, outcome), paste(s$scenario_id, s$outcome))]
order_labels <- c("Oldest first", "Ages 15-49\nahead of 50-69s")
b <- data.frame(id = c(oldest, younger), order = factor(rep(order_labels, each = 4), order_labels),
                supply = c(as_supply(oldest), as_supply(younger, younger)))
b$infections <- value(b$id, "infections") / 1e6
b$deaths <- value(b$id, "all_deaths") / 1e3
steady_b <- b[!b$id %in% c("C5", "C6"), ]
order_text <- data.frame(order = factor(order_labels, order_labels), infections = c(51.5, 47.2),
                         deaths = c(258, 289), hjust = c(0, 1))
pB <- ggplot(b, aes(infections, deaths)) +
  geom_path(data = steady_b, aes(linetype = order), colour = "grey55", linewidth = 0.7) +
  geom_point(aes(fill = supply, shape = order), size = 5, colour = "white", stroke = 0.7) +
  geom_label(data = order_text, aes(label = order, hjust = hjust), size = 4.8, lineheight = 0.95,
             fontface = "bold", colour = "grey20", fill = "white", linewidth = 0) +
  scale_fill_manual(values = supply_cols) +
  scale_shape_manual(values = setNames(c(21, 24), order_labels)) +
  scale_linetype_manual(values = setNames(c("solid", "dashed"), order_labels)) +
  scale_x_continuous(breaks = seq(40, 60, 5), expand = expansion(mult = 0.06)) +
  scale_y_continuous(breaks = seq(240, 300, 20), expand = expansion(mult = 0.06)) +
  labs(x = "Infections (millions)", y = "Deaths (thousands)",
       title = "B  Infections and deaths as supply grows") +
  my_theme

## ------------------------------------------------- C: what remains over B1
h <- read.csv("headline_contrasts.csv", stringsAsFactors = FALSE)
h <- h[h$measure == "difference" & h$outcome %in% outcomes, ]
stopifnot(all(h$region == "england"), all(h$period == "total"), all(h$age_group == "all"))
cc <- h[h$scenario_id %in% oldest & h$reference_id == "B1", ]
stopifnot(nrow(cc) == 12)
unit <- c(infections = 1e6, admissions = 1e3, all_deaths = 1e3)
facet_labels <- c(infections = "Infections (millions)", admissions = "Hospital admissions (thousands)",
                  all_deaths = "Deaths, any setting (thousands)")
c_plot <- cbind(cc[c("scenario_id", "outcome")], cc[est] / unit[cc$outcome])
c_plot$supply <- as_supply(c_plot$scenario_id)
c_plot$facet <- factor(facet_labels[c_plot$outcome], facet_labels)
c_plot$label <- sprintf(ifelse(c_plot$outcome == "infections", "%.1f", "%.0f"), c_plot$mean)
pC <- ggplot(c_plot, aes(supply, mean)) +
  geom_col(aes(fill = supply), width = 0.72) +
  geom_linerange(aes(ymin = cri_lower, ymax = cri_upper), colour = "black", linewidth = 0.8) +
  geom_label(aes(y = cri_upper, label = label), vjust = -0.15, size = 5, fontface = "bold", colour = "grey20",
             fill = "white", linewidth = 0, label.padding = unit(0.12, "lines")) +
  facet_wrap(~facet, scales = "free_y") +
  scale_fill_manual(values = supply_cols) +
  scale_y_continuous(limits = c(0, NA), expand = expansion(mult = c(0, 0.12))) +
  labs(x = NULL, y = "Extra compared with\nthe 2020 population",
       title = "C  Extra burden that remains in 2047, oldest first") +
  my_theme + theme(panel.grid.major.x = element_blank(), panel.spacing.x = unit(26, "pt"),
                   axis.text.x = element_blank())

## ---------------------------------------------------- SI table: C9 and C10
## All rows are from the 07 tables except C10 - B1, which 07 does not hold. It is
## computed here as 07 would, from the same 06 runs. It changes the population
## and the order together; the same-rule reference of C10 is C4.
read_draws <- function(id) {
  x <- readRDS(file.path("draws", paste0(id, ".rds")))
  x <- x[x$region == "england" & x$period == "total" & x$age_group == "all" & x$outcome %in% outcomes, ]
  stopifnot(unique(x$scenario_id) == id, nrow(x) == 3 * param_iterations)
  x[order(match(x$outcome, outcomes), x$iteration), ]
}
summarise_draws <- function(v, outcome) {
  do.call(rbind, lapply(outcomes, function(o) {
    q <- quantile(v[outcome == o], c(0.025, 0.975), names = FALSE)
    data.frame(outcome = o, mean = mean(v[outcome == o]), cri_lower = q[1], cri_upper = q[2])
  }))
}
draws <- lapply(c(B1 = "B1", C10 = "C10"), read_draws)
pair_cols <- c("outcome", "iteration", "posterior_row")
stopifnot(isTRUE(all.equal(draws$C10[pair_cols], draws$B1[pair_cols], check.attributes = FALSE)))
for (id in names(draws)) { # the draws give the 07 values
  check <- summarise_draws(draws[[id]]$value, draws[[id]]$outcome)
  from_07 <- s[s$scenario_id == id, ]
  stopifnot(isTRUE(all.equal(check[est], from_07[match(outcomes, from_07$outcome), est], check.attributes = FALSE)))
}
c10_b1 <- summarise_draws(draws$C10$value - draws$B1$value, draws$C10$outcome)

contrast <- function(id, ref) {
  x <- h[h$scenario_id == id & h$reference_id == ref, ]
  stopifnot(nrow(x) == 3)
  x[match(outcomes, x$outcome), c("outcome", est)]
}
total_of <- function(id) {
  x <- s[s$scenario_id == id, ]
  x[match(outcomes, x$outcome), c("outcome", est)]
}
si <- list("C9: everyone willing reached, oldest first" = total_of("C9"),
           "C10: everyone willing reached, ages 15-49 ahead of 50-69s" = total_of("C10"),
           "C9 - A2_central" = contrast("C9", "A2_central"),
           "C10 - A2_central" = contrast("C10", "A2_central"),
           "C9 - B1" = contrast("C9", "B1"),
           "C10 - B1" = c10_b1,
           "C10 - C9" = contrast("C10", "C9"))
si_text <- function(x, digits) {
  f <- function(v) { v <- formatC(v, format = "f", digits = digits, big.mark = ","); sub("^-(0\\.?0*)$", "\\1", v) }
  sprintf("%s (%s to %s)", f(x$mean), f(x$cri_lower), f(x$cri_upper))
}
write.csv(do.call(rbind, lapply(names(si), function(n) {
  id <- sub(":.*", "", n)
  x <- si[[n]]
  cell <- function(o, digits) si_text(x[x$outcome == o, est] / unit[[o]], digits)
  data.frame(row = n, doses_given_vs_2020_22 = if (id %in% names(given)) sprintf("%+.0f%%", given[[id]]) else "",
             infections_millions = cell("infections", 2), admissions_thousands = cell("admissions", 1),
             deaths_any_setting_thousands = cell("all_deaths", 1))
})), "SI_table_C9_C10.csv", row.names = FALSE)

## ------------------------------------------------------------------- values
## Everything plotted, every number in the caption, the SI table unrounded, and the
## paired contrasts the text needs
shares <- read.csv("supply_shares.csv", stringsAsFactors = FALSE)
shares <- shares[shares$region == "england" & shares$period == "total" & shares$age_group == "all" &
                   shares$outcome %in% outcomes, ]
pairs <- rbind(c("A2_central", "C1"), c("C7", "A2_central"), c("C5", "A2_central"), c("C5", "C7"),
               c("C4", "B1"), c("C2", "C1"), c("C3", "A2_central"), c("C8", "C7"), c("C6", "C5"))
population <- read.csv("coverage_summary.csv", stringsAsFactors = FALSE)
population <- population[population$region == "england" & population$dose == 1, ]
stopifnot(!"all" %in% population$age_group)
population <- tapply(population$population, population$scenario_id, sum)
early_deaths <- contrast("C5", "C7")
early_deaths <- early_deaths[early_deaths$outcome == "all_deaths", ]
row <- function(panel, item, outcome, values) cbind(data.frame(panel = panel, item = item, outcome = outcome), values)
no_interval <- function(m) data.frame(mean = unname(m), cri_lower = NA, cri_upper = NA)
in_caption <- rbind(
  row("caption", oldest, "extra_doses_supplied_pct_overall", no_interval(supplied)),
  row("caption", paste("C5, highest two-week period, from", a$start[a$id == "C5"][which.max(a$extra[a$id == "C5"])]),
      "extra_doses_supplied_pct", no_interval(max(a$extra[a$id == "C5"]))),
  row("caption", "C7 - C5 (deaths averted by following each age group)", "all_deaths",
      data.frame(mean = -early_deaths$mean, cri_lower = -early_deaths$cri_upper, cri_upper = -early_deaths$cri_lower)),
  row("caption", "ages 15-49 first, largest shortfall of doses given below supply", "percentage_points",
      no_interval(max(supplied - given[younger]))),
  row("caption", "2047 v. 2020", "population_growth_pct",
      no_interval(100 * (population[["A2_central"]] / population[["B1"]] - 1))),
  row("caption", "paired simulations", "count", no_interval(param_iterations)))
shown <- s[s$scenario_id %in% b$id & s$outcome %in% c("infections", "all_deaths"), ]
write.csv(rbind(
  in_caption,
  row("A", paste(a$id, a$start), "extra_doses_supplied_pct", no_interval(a$extra)),
  row("A-C", names(given), "extra_doses_given_pct", no_interval(given)),
  row("B", shown$scenario_id, shown$outcome, shown[est]),
  row("C", paste(cc$scenario_id, "- B1"), cc$outcome, cc[est]),
  do.call(rbind, lapply(names(si), function(n) row("SI table", n, si[[n]]$outcome, si[[n]][est]))),
  do.call(rbind, lapply(seq_len(nrow(pairs)), function(i) {
    x <- contrast(pairs[i, 1], pairs[i, 2])
    row("text", paste(pairs[i, 1], "-", pairs[i, 2]), x$outcome, x[est])
  })),
  row("text", paste(shares$scenario_id, "share of C1 - B1 removed, %"), shares$outcome,
      data.frame(mean = shares$share_ratio_of_means, shares[c("cri_lower", "cri_upper")]))),
  "fig4_values.csv", row.names = FALSE, na = "")

## ------------------------------------------------------------------- stitch
white <- theme(plot.background = element_rect(fill = "white", colour = NA))
dir.create("panels", showWarnings = FALSE)
save_panel <- function(name, p, width) {
  ggsave(file.path("panels", paste0(name, ".png")), wrap_elements(full = supply_key) / wrap_elements(full = p) +
           plot_layout(heights = c(0.08, 1)) & white,
         width = width, height = 6, dpi = 320)
}
save_panel("Fig4A_extra_doses", pA, 12)
save_panel("Fig4B_infections_deaths", pB, 12)
save_panel("Fig4C_extra_burden", pC, 12)
fig4 <- supply_key / wrap_elements(full = pA | pB) / wrap_elements(full = pC) +
  plot_layout(heights = c(0.09, 1.1, 1)) & white
ggsave("Fig4.png", fig4, width = 14, height = 11, dpi = 300)
ggsave("Fig4.pdf", fig4, width = 14, height = 11)
