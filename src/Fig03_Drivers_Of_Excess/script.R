## Figure 3: what drives the excess burden in 2047.
##
## A) Whole period: the excess built up from its components
## B) The same components by epidemic period
## C) The same components by age group, 0-74 and 75+ on separate axes
## D) Ageing ratio with and without vaccination (B4), by period
##
## Population size, age structure, and vaccine supply and timing are Shapley
## values (D-011; shapley.csv in 07): each factor's contribution averaged over
## the six orders in which the three can be switched on. They sum to
## A2_central - A1. The headline excess is against the same rule in 2020 (B1;
## D-004), so a fourth component, A1 - B1, closes the gap (D-004 item 4). The
## four sum exactly to A2_central - B1, the excess in Figure 2. A1 - B1 is not
## independent of the vaccine value: B1 is also the vaccine-alone corner (D-011
## amendment).
##
## PROPOSED CAPTION (numbers in [ ] come from fig3_values.csv; recheck them if
## 06 or 07 is re-run)
## Figure 3: Age structure, not vaccine supply, drives most of the additional
## deaths in an older population. Components of the additional infections,
## hospital admissions and deaths in England in the 2047 central population
## projection, compared with the 2020 population under the same vaccine
## allocation rule. (A) Whole period, to 24 February 2022, with each component
## starting where the previous one ends. (B) By epidemic period. (C) By age
## group, with ages 75 and over on a separate scale; points show the net change.
## Population size is the effect of a larger population; age structure, of the
## 2047 age structure; and vaccine supply and timing, of allocating doses,
## scaled to total population, through the priority queue, instead of giving
## each age group its observed coverage. Because the effect of each depends on
## the others, we report Shapley values: the mean contribution over all six
## orders in which the three can be added. Open circles in A show the
## contribution in each order. The vaccine component for deaths is close to zero
## ([0.8 (-0.4 to 1.9)] thousand) because it averages opposite effects, from
## [-4.6] to [+5.8] thousand: the same programme is less adequate in an older
## population. The allocation rule component is the difference, in the 2020
## population, between the rollout that took place and the modelled queue used as
## the reference. Of the excess over the 2020 pandemic as it occurred, which
## leaves that component out, age structure accounts for [71]% of deaths, [57]%
## of admissions and [8]% of infections. (D) Ratio of cumulative outcomes in 2047
## to those in 2020 with vaccination (circles) and in simulations with no
## vaccination (triangles). Paired within simulations, the ratio for deaths over
## the whole period is [1.04 (0.97-1.12)] times as large with vaccination as
## without, and [1.19 (1.11-1.27)] times in the Delta period. Bars and points
## show means, and error bars 95% intervals, across 2,000 paired simulations.
## Deaths are in any setting. Simulations without vaccination keep the same
## transmission rates over time, so they do not represent how people or
## governments would have responded.

lancet_cols <- ggsci::pal_lancet("lanonc")(8)
outcome_labels <- c(admissions = "Hospital admissions",
                    all_deaths = "Deaths, any setting")
outcome_cols <- setNames(lancet_cols[c(4, 5)], unname(outcome_labels)) # as Figs 1-2
period_labels <- c(pre_delta = "Pre-Delta\nto May\n2021", delta = "Delta\nJun-Nov\n2021",
                   omicron = "Omicron\nDec 2021-\nFeb 2022")
age_levels <- c("0-4", "5-9", "10-14", "15-19", "20-24", "25-29", "30-34",
                "35-39", "40-44", "45-49", "50-54", "55-59", "60-64", "65-69",
                "70-74", "75-79", "80+")
## Hues not used for an outcome or a population in Figs 1-2
link_labels <- c(size = "Population size", age = "Age structure",
                 vaccine = "Vaccine supply and timing",
                 rule = "Allocation rule in 2020")
link_cols <- setNames(c("#2f4b7c", "#e6ab02", "#c2478d", "grey68"),
                      unname(link_labels))

## As Figs 1-2
my_theme <- theme_minimal(base_size = 14) +
  theme(
    plot.title = element_text(size = 16, face = "bold", margin = margin(b = 6)),
    axis.title = element_text(size = 14),
    axis.text = element_text(size = 12),
    axis.title.y = element_text(size = 16),
    axis.text.y = element_text(size = 14),
    strip.text = element_text(size = 14),
    legend.title = element_blank(),
    legend.text = element_text(size = 13),
    panel.grid.minor = element_blank(),
    panel.grid.major.x = element_blank(),
    panel.grid.major.y = element_line(color = "gray90"),
    plot.title.position = "plot",
    plot.margin = margin(t = 8, r = 12, b = 8, l = 8))

## -------------------------------------------------------------------- inputs
est <- c("mean", "cri_lower", "cri_upper")
label_outcome <- function(x) factor(outcome_labels[x], levels = unname(outcome_labels))
outcomes_a <- c("infections", names(outcome_labels)) # infections in panel A only
cols_in <- c("component", "outcome", "period", "age_group", est)

## The three factors: Shapley values, and the contribution in each order
shap <- read.csv("shapley.csv", stringsAsFactors = FALSE)
shap <- shap[shap$region == "england" & shap$outcome %in% outcomes_a &
               shap$factor != "total", ]
shap$component <- link_labels[shap$factor]
by_order <- shap[shap$order != "shapley", ]
stopifnot(length(unique(by_order$order)) == 6)

## The allocation rule and the total. 07 reports the rule as B1 - A1; the
## build-up needs A1 - B1
dec <- read.csv("decomposition.csv", stringsAsFactors = FALSE)
dec <- dec[dec$region == "england" & dec$outcome %in% outcomes_a, ]
rule <- dec[dec$link == "allocation_rule_error", ]
rule[est] <- -rule[c("mean", "cri_upper", "cri_lower")]
rule$component <- link_labels[["rule"]]
total <- dec[dec$link == "total_same_rule", ]
links <- rbind(shap[shap$order == "shapley", cols_in], rule[cols_in])
links$component <- factor(links$component, levels = unname(link_labels))
stopifnot(!anyNA(links), !anyNA(total[est]), !anyNA(by_order[est]))

## The components must sum to the Figure 2 excess, in every period and age group
key <- function(x) paste(x$outcome, x$period, x$age_group)
sums <- tapply(links$mean, key(links), sum)
stopifnot(all(table(key(links)) == length(link_labels)),
          setequal(names(sums), key(total)),
          max(abs(sums[key(total)] - total$mean)) < 1e-6 * max(abs(total$mean)))

## -------------------------------------------------------------- A: build-up
unit_a <- c(infections = 1e6, admissions = 1e3, all_deaths = 1e3)
label_a <- c(infections = "Infections (millions)",
             admissions = "Hospital admissions (thousands)",
             all_deaths = "Deaths, any setting (thousands)")
a <- links[links$period == "total" & links$age_group == "all", ]
a <- a[order(a$outcome, a$component), ]
a$end <- ave(a$mean, a$outcome, FUN = cumsum)
a$start <- a$end - a$mean
a$x <- as.numeric(a$component)
a_tot <- total[total$period == "total" & total$age_group == "all", ]
bars <- rbind(
  data.frame(a[c("outcome", "x", "start", "end", est)], fill = as.character(a$component)),
  data.frame(a_tot["outcome"], x = 5, start = 0, end = a_tot$mean, a_tot[est], fill = "Total"))
## Each component's interval, and its value in each order, are drawn from the
## start of its own bar
bars$lo <- bars$start + bars$cri_lower
bars$hi <- bars$start + bars$cri_upper
ord <- by_order[by_order$period == "total" & by_order$age_group == "all", ]
m <- match(paste(ord$outcome, ord$component), paste(bars$outcome, bars$fill))
ord$x <- bars$x[m]
ord$y <- bars$start[m] + ord$mean
top_order <- tapply(ord$y, paste(ord$outcome, ord$x), max)[paste(bars$outcome, bars$x)]
bars$top <- pmax(bars$hi, top_order, na.rm = TRUE)
for (v in c("start", "end", "lo", "hi", "top", "mean")) bars[[v]] <- bars[[v]] / unit_a[bars$outcome]
ord$y <- ord$y / unit_a[ord$outcome]
bars$label <- factor(label_a[bars$outcome], levels = unname(label_a))
ord$label <- factor(label_a[ord$outcome], levels = unname(label_a))
bars$text <- sprintf(ifelse(bars$fill == "Total", "%.1f", "%+.1f"), bars$mean)
joins <- bars[bars$x < 5, ]

pA <- ggplot(bars) +
  geom_segment(data = joins, aes(x = x + 0.36, xend = x + 0.64, y = end, yend = end),
               colour = "grey50", linewidth = 0.4) +
  geom_rect(aes(xmin = x - 0.36, xmax = x + 0.36, ymin = start, ymax = end, fill = fill)) +
  geom_errorbar(aes(x = x - 0.1, ymin = lo, ymax = hi), width = 0.16,
                linewidth = 0.6, colour = "grey20") +
  geom_point(data = ord, aes(x = x + 0.2, y = y, shape = "Each order"),
             size = 1.9, stroke = 0.7, fill = "white", colour = "grey20") +
  geom_text(aes(x = x, y = top, label = text), vjust = -0.7, size = 4.3,
            colour = "grey15") +
  facet_wrap(~label, scales = "free_y") +
  scale_fill_manual(values = c(link_cols, Total = "grey25"), guide = "none") +
  scale_shape_manual(values = c(`Each order` = 21)) +
  scale_x_continuous(breaks = 1:5, labels = c("Size", "Age", "Vaccine", "2020\nrule", "Total")) +
  scale_y_continuous(limits = c(0, NA), expand = expansion(mult = c(0, 0.09))) +
  labs(title = "A)   Components of the additional burden in 2047", x = NULL, y = "Excess") +
  my_theme +
  theme(axis.text.x = element_text(size = 12), panel.spacing.x = unit(1, "lines"),
        legend.position = c(0.065, 0.04), legend.justification = c(0, 0),
        legend.key.width = unit(0.8, "lines"))

links <- links[links$outcome %in% names(outcome_labels), ]
links$label <- label_outcome(links$outcome)
total_all <- total
total <- total[total$outcome %in% names(outcome_labels), ]
total$label <- label_outcome(total$outcome)

## -------------------------------------------------------------- B: by period
b <- links[links$period != "total" & links$age_group == "all", ]
b$period_label <- factor(period_labels[b$period], levels = unname(period_labels))
dodge <- position_dodge(width = 0.84)

pB <- ggplot(b, aes(period_label, mean / 1e3, fill = component)) +
  geom_col(position = dodge, width = 0.8) +
  geom_errorbar(aes(ymin = cri_lower / 1e3, ymax = cri_upper / 1e3),
                position = dodge, width = 0.3, linewidth = 0.5, colour = "grey20") +
  geom_hline(yintercept = 0, colour = "black", linewidth = 0.4) +
  facet_wrap(~label, scales = "free_y") +
  scale_fill_manual(values = link_cols) +
  scale_y_continuous(expand = expansion(mult = c(0.03, 0.05))) +
  labs(title = "B)   Components by epidemic period", x = NULL,
       y = "Excess (thousands)") +
  my_theme +
  theme(legend.position = c(1.02, 1), legend.justification = c(1, 1),
        legend.text = element_text(size = 12), legend.key.size = unit(1, "lines"),
        axis.text.x = element_text(size = 11), panel.spacing.x = unit(1.2, "lines"))

## ----------------------------------------------------------------- C: by age
## Ages 75+ hold most of the excess, so each outcome has two scales
cc <- links[links$period == "total" & links$age_group != "all", ]
net <- total[total$period == "total" & total$age_group != "all", ]
old <- c("75-79", "80+")

panel_c <- function(outcome, older) {
  pick <- function(d) {
    d <- d[d$outcome == outcome & (d$age_group %in% old) == older, ]
    d$age_group <- factor(d$age_group, levels = intersect(age_levels, d$age_group))
    d
  }
  ggplot(pick(cc), aes(age_group, mean / 1e3)) +
    geom_col(aes(fill = component), width = 0.8, position = position_stack(reverse = TRUE)) +
    geom_hline(yintercept = 0, colour = "black", linewidth = 0.4) +
    geom_errorbar(data = pick(net), aes(ymin = cri_lower / 1e3, ymax = cri_upper / 1e3),
                  width = 0.25, linewidth = 0.5, colour = "grey20") +
    geom_point(data = pick(net), aes(shape = "Net change"), size = 1.9, fill = "white",
               colour = "grey20", stroke = 0.8) +
    scale_fill_manual(values = link_cols, guide = "none") +
    scale_shape_manual(values = c(`Net change` = 21)) +
    scale_y_continuous(expand = expansion(mult = c(0.03, 0.06))) +
    labs(subtitle = if (older) "75+" else paste0(outcome_labels[[outcome]], ", 0-74"),
         x = if (!older) "Age group",
         y = if (!older && outcome == "admissions") "Excess (thousands)") +
    my_theme +
    theme(axis.text.x = element_text(size = 10.5, angle = 60, hjust = 1),
          plot.subtitle = element_text(size = 14, hjust = 0.5),
          plot.title.position = "panel",
          plot.margin = margin(t = 2, r = 6, b = 2, l = 4),
          legend.position = if (!older && outcome == "admissions") c(0.01, 1) else "none",
          legend.justification = c(0, 1))
}
pC <- (panel_c("admissions", FALSE) | panel_c("admissions", TRUE) |
         panel_c("all_deaths", FALSE) | panel_c("all_deaths", TRUE)) +
  plot_layout(widths = c(3.4, 1, 3.4, 1)) +
  plot_annotation(title = "C)   Components by age",
                  theme = theme(plot.title = element_text(size = 16, face = "bold"),
                                plot.margin = margin(t = 8, r = 12, b = 8, l = 8)))

## ----------------------------------------- D: with and without vaccination
s <- read.csv("scenario_summaries.csv", stringsAsFactors = FALSE)
pairs_d <- c(A2_central = "B1", B4_2047 = "B4_2020")
s <- s[s$region == "england" & s$age_group == "all" & s$measure == "ratio" &
         s$outcome %in% names(outcome_labels) &
         s$reference_id == pairs_d[s$scenario_id] & s$scenario_id %in% names(pairs_d), ]
stopifnot(nrow(s) == 2 * 2 * 4, !anyNA(s[est]))
periods_d <- c(period_labels, total = "Whole\nperiod")
s$period_label <- factor(periods_d[s$period], levels = unname(periods_d))
s$label <- label_outcome(s$outcome)
s$vaccination <- factor(ifelse(s$scenario_id == "A2_central", "With vaccination",
                               "No vaccination"),
                        levels = c("With vaccination", "No vaccination"))
dodge_d <- position_dodge(width = 0.5)

pD <- ggplot(s, aes(period_label, mean, colour = label, shape = vaccination)) +
  geom_hline(yintercept = 1, colour = "black", linewidth = 0.4) +
  geom_vline(xintercept = 3.5, colour = "grey75", linewidth = 0.4) +
  geom_errorbar(aes(ymin = cri_lower, ymax = cri_upper), position = dodge_d,
                width = 0.22, linewidth = 0.8) +
  geom_point(position = dodge_d, size = 3.4) +
  facet_wrap(~label) +
  scale_colour_manual(values = outcome_cols, guide = "none") +
  scale_shape_manual(values = c(`With vaccination` = 19, `No vaccination` = 17)) +
  scale_y_continuous(breaks = seq(1, 2, 0.2), limits = c(0.98, 2.12)) +
  labs(title = "D)   Effect of ageing with and without vaccination", x = NULL,
       y = "Ratio, 2047 to 2020") +
  my_theme +
  theme(legend.position = c(0.01, 1), legend.justification = c(0, 1),
        axis.text.x = element_text(size = 11), panel.spacing.x = unit(1.2, "lines"))

## Paired: how much larger the ageing ratio is with vaccination than without
draws <- lapply(setNames(nm = c(names(pairs_d), unname(pairs_d))), function(id) {
  x <- readRDS(file.path("runs", id, "per_draw_summary.rds"))
  stopifnot(identical(unique(x$scenario_id), id))
  x <- x[x$region == "england" & x$age_group == "all" &
           x$outcome %in% names(outcome_labels), ]
  x <- x[order(x$outcome, x$period, x$iteration), ]
  stopifnot(nrow(x) == 2 * 4 * param_iterations)
  x
})
for (d in draws[-1]) {
  stopifnot(identical(d$iteration, draws[[1]]$iteration),
            identical(d$period, draws[[1]]$period),
            identical(d$outcome, draws[[1]]$outcome))
}
with_vacc <- draws$A2_central$value / draws$B1$value
no_vacc <- draws$B4_2047$value / draws$B4_2020$value
by_key <- function(v) split(v, paste(draws[[1]]$outcome, draws[[1]]$period))
## These 06 runs must be the ones 07 summarised
check <- c(sapply(by_key(with_vacc), mean), sapply(by_key(no_vacc), mean))
s_key <- paste(s$outcome, s$period)
w <- s$scenario_id == "A2_central"
n <- length(check) / 2
stopifnot(isTRUE(all.equal(unname(check[1:n][s_key[w]]), s$mean[w])),
          isTRUE(all.equal(unname(check[n + 1:n][s_key[!w]]), s$mean[!w])))
ror <- do.call(rbind, lapply(names(by_key(with_vacc)), function(k) {
  v <- by_key(with_vacc / no_vacc)[[k]]
  data.frame(outcome = sub(" .*", "", k), period = sub(".* ", "", k), mean = mean(v),
             cri_lower = quantile(v, 0.025), cri_upper = quantile(v, 0.975))
}))

## ------------------------------------------------------------------- values
cols <- c("period", "age_group", "outcome", "quantity", est)
shares <- read.csv("shapley_shares.csv", stringsAsFactors = FALSE)
shares <- shares[shares$region == "england" & shares$age_group == "all" &
                   shares$outcome %in% outcomes_a, ]
vals <- rbind(
  cbind(panel = "A-C", transform(rbind(shap[shap$order == "shapley", cols_in], rule[cols_in]),
                                 quantity = component)[cols]),
  cbind(panel = "A-C", transform(total_all, quantity = "Total, A2_central - B1")[cols]),
  cbind(panel = "A circles", transform(by_order[by_order$age_group == "all", ],
                                       quantity = paste0(component, " [", order, "]"))[cols]),
  cbind(panel = "D", transform(s, quantity = paste("ratio", scenario_id, "to",
                                                   reference_id))[cols]),
  cbind(panel = "caption", transform(ror, age_group = "all",
    quantity = "ratio with vaccination / ratio without")[cols]),
  cbind(panel = "caption", transform(shares, mean = share_ratio_of_means, cri_lower = NA,
    cri_upper = NA, quantity = paste0(link_labels[factor], ", % of A2_central - A1"))[cols]))
write.csv(vals, "fig3_values.csv", row.names = FALSE)

## ------------------------------------------------------------------- stitch
dir.create("panels", showWarnings = FALSE)
save_panel <- function(name, p, width) {
  ggsave(file.path("panels", paste0(name, ".png")), p, width = width,
         height = 5.6, dpi = 320, bg = "white")
}
save_panel("Fig3A_build_up", pA, 10.5)
save_panel("Fig3B_by_period", pB, 8.2)
save_panel("Fig3C_by_age", pC, 10.5)
save_panel("Fig3D_without_vaccination", pD, 7.6)

top <- (pA | pB) + plot_layout(widths = c(1.45, 1))
bottom <- (wrap_elements(full = pC) | pD) + plot_layout(widths = c(1.45, 1))
fig3 <- wrap_elements(full = top) / wrap_elements(full = bottom) &
  theme(plot.background = element_rect(fill = "white", colour = NA),
        plot.margin = margin(0, 0, 0, 0))
ggsave("Fig3.png", fig3, width = 18, height = 12, dpi = 300)
ggsave("Fig3.pdf", fig3, width = 18, height = 12)
