## Supplementary figure: how many vaccine doses, and who gets them first.
##
## Message: in an older, larger England the 2020-22 number of doses no longer
## reaches everyone who would accept one. What that costs depends on who is left
## at the back of the queue: least if it is people under 40, most if it is
## people aged 50-69. Either change is costly; together they cost more than the sum.
##
## A) The four programmes, as final first-dose coverage by age: who misses out
## B) What each change adds to admissions and deaths, from the central programme
## C) What the change of order does to infections, admissions and deaths, in %,
##    in 2020 and in 2047 with and without enough doses
## A separate panel for the SI gives the effect of the order by age group.
##
## The programmes are supply (doses grow with the total population, or the
## historic number) x order (the JCVI queue, or under-50s, ages 15-49, ahead of
## 50-69s, with ages 5-14 last): A2_central, C3, C1, C2. Both orders start the same
## way (health workers, 70+, clinically vulnerable), so "younger adults first" would
## mislead. The model cannot separate 15-17s from 18-19s, so they move with the adults.
## C4 and B1 are the two orders in the 2020 population.
##
## Effects are computed per draw in 07 and then summarised, the extra cost of
## combining the two changes included: (C2 - C1) - (C3 - A2_central).
##
## Two claims made for the earlier version of this figure are NOT made here:
##  - "supply matters more than order": true from the central programme, but once
##    doses are short the order costs more deaths (29.8k) than the shortage (19.6k)
##  - "ageing doubles the cost of the order": in % the 2020 and 2047 effects are
##    alike when doses grow with the population. The shortage is what raises it.
##
## PROPOSED CAPTION (numbers in [ ] come from supply_versus_allocation_values.csv; recheck them if
## 07 is re-run)
## Supplementary Figure [n]: An older population needs more vaccine doses, and protecting people
## aged 50-69 matters most when doses are short. England, to 24 February 2022.
## (A) First-dose coverage by age at the end of the simulation in the 2047
## population, under four vaccination programmes. Doses either grow with the total
## population or stay at the number given historically [(12% fewer)]. Both
## orders begin with health workers, people aged 70 and over and those who are
## clinically vulnerable; they differ in whether people aged 50-69 or people aged
## 15-49 come next. Ages 5-14 come last in both, alongside other under-30s when
## the oldest go first; neither order has a later start for children. Orange: people who would have accepted a vaccine, at the
## uptake seen by February 2022, but had not been reached. The top-left programme
## is the central 2047 scenario used in the rest of the paper. (B) Additional
## hospital admissions and deaths (any setting) relative to that programme. With
## both changes the total exceeds the sum of the two separate effects; the excess
## is shown in purple. (C) Percentage change in cumulative infections, admissions
## and deaths when people aged 15-49 are vaccinated ahead of those aged 50-69, for
## the same population and number of doses. Bars and points are means and lines
## 95% intervals over 2,000 paired simulations.

lancet_cols <- ggsci::pal_lancet("lanonc")(8)
col_supply <- lancet_cols[7]
col_order <- lancet_cols[1]
col_both <- lancet_cols[5]
col_reached <- "#9fb8cf"
col_missed <- "#e6550d"

programmes <- c("A2_central", "C3", "C1", "C2")
supply_labels <- c("Doses grow with\nthe population", "Same number of\ndoses as 2020-22")
order_labels <- c("Oldest first (the order used in 2021)", "Ages 15-49 ahead of 50-69s")
supply_of <- setNames(factor(supply_labels[c(1, 1, 2, 2)], supply_labels), programmes)
order_of <- setNames(factor(order_labels[c(1, 2, 1, 2)], order_labels), programmes)
age_levels <- c(paste0(seq(0, 75, 5), "-", seq(4, 79, 5)), "80+")

fig_theme <- theme_minimal(base_size = 9) +
  theme(panel.grid.minor = element_blank(),
        plot.title = element_text(face = "bold", size = 10.5),
        plot.subtitle = element_text(size = 8, colour = "grey30"),
        plot.title.position = "plot",
        strip.text = element_text(face = "bold", size = 8.5),
        axis.title = element_text(size = 8),
        axis.text = element_text(size = 7.5, colour = "grey25"),
        legend.position = "top", legend.justification = "left",
        legend.key.size = unit(8, "pt"), legend.text = element_text(size = 8),
        legend.margin = margin(0, 0, 0, 0), legend.box.spacing = unit(3, "pt"))

## ---------------------------------------------------------------- data ----
england <- function(file) {
  x <- read.csv(file, stringsAsFactors = FALSE)
  x[x$region == "england", ]
}
factorial <- england("module_c_factorial.csv")
contrasts <- england("headline_contrasts.csv")
coverage <- england("coverage_summary.csv")
factorial <- factorial[factorial$period == "total", ]

## ------------------------------------------------------------- panel A ----
## People who would accept a vaccine: the uptake reached in the historic
## rollout (A1), which is also the ceiling of both queues
dose1 <- coverage[coverage$dose == 1, ]
uptake <- dose1[dose1$scenario_id == "A1", ]
a <- dose1[dose1$scenario_id %in% programmes, ]
stopifnot(nrow(a) == 4 * length(age_levels), nrow(uptake) == length(age_levels))
a$uptake <- uptake$mean[match(a$age_group, uptake$age_group)]
a$missed <- pmax(a$uptake - a$mean, 0)
a$supply <- supply_of[a$scenario_id]
a$order <- order_of[a$scenario_id]
missed <- a %>%
  group_by(scenario_id, supply, order) %>%
  summarise(people = sum(missed * population) / 1e6, .groups = "drop") %>%
  mutate(label = sprintf("%.1f million\nnot reached", people))
a <- a[!a$age_group %in% c("0-4", "5-9"), ]
a_long <- rbind(data.frame(a[c("supply", "order", "age_group")], part = "Vaccinated", value = a$mean),
                data.frame(a[c("supply", "order", "age_group")],
                           part = "Would accept a vaccine, but not reached", value = a$missed))
a_long$part <- factor(a_long$part, rev(c("Vaccinated", "Would accept a vaccine, but not reached")))
a_long$age_group <- factor(a_long$age_group, age_levels[-(1:2)])

panel_a <- ggplot(a_long, aes(age_group, value)) +
  geom_col(aes(fill = part), width = 0.85) +
  geom_text(data = missed, aes(x = 0.6, y = 1.21, label = label), hjust = 0, vjust = 1,
            size = 2.6, lineheight = 0.95, fontface = "bold", colour = "grey20") +
  facet_grid(supply ~ order, switch = "y") +
  scale_fill_manual(values = c("Vaccinated" = col_reached,
                               "Would accept a vaccine, but not reached" = col_missed),
                    breaks = c("Vaccinated", "Would accept a vaccine, but not reached"), name = NULL) +
  scale_y_continuous(labels = scales::percent_format(accuracy = 1), breaks = c(0, 0.5, 1),
                     limits = c(0, 1.22), expand = expansion(mult = c(0, 0))) +
  scale_x_discrete(breaks = age_levels[seq(3, 17, 2)]) +
  labs(x = "Age group (years)", y = "First-dose coverage by February 2022",
       title = "A  The number of doses and the order decide who is left unvaccinated",
       subtitle = "Four vaccination programmes in the 2047 population. Top left is the programme used in the rest of the paper.") +
  fig_theme +
  theme(strip.placement = "outside", panel.grid.major.x = element_blank(),
        strip.text.y.left = element_text(angle = 0), panel.spacing.x = unit(14, "pt"))

## ------------------------------------------------------------- panel B ----
outcomes_b <- c(admissions = "Extra hospital admissions (thousands)",
                all_deaths = "Extra deaths (thousands)")
rows_b <- c(supply = "Same number of\ndoses as 2020-22", order = "Ages 15-49 ahead\nof 50-69s",
            both = "Both changes")
parts_b <- c(supply = "Same number of doses as 2020-22", order = "Ages 15-49 ahead of 50-69s",
             extra = "Extra cost of doing both")
pick <- function(effect, outcome) {
  x <- factorial[factorial$effect == effect & factorial$age_group == "all" &
                   factorial$outcome == outcome, ]
  stopifnot(nrow(x) == 1)
  x[c("mean", "cri_lower", "cri_upper")]
}
both <- contrasts[contrasts$scenario_id == "C2" & contrasts$reference_id == "A2_central" &
                    contrasts$measure == "difference", ]
b <- do.call(rbind, lapply(names(outcomes_b), function(o) {
  s <- pick("historic_supply_under_jcvi", o)
  q <- pick("order_under_scaled_supply", o)
  e <- pick("interaction", o)
  t <- both[both$outcome == o, c("mean", "cri_lower", "cri_upper")]
  stopifnot(abs(s$mean + q$mean + e$mean - t$mean) < 1e-6 * t$mean)
  data.frame(outcome = o, row = c("supply", "order", "both", "both", "both", "total"),
             part = c("supply", "order", "supply", "order", "extra", "total"),
             rbind(s, q, s, q, e, t))
}))
b_seg <- b[b$row != "total", ]
b_seg$facet <- factor(outcomes_b[b_seg$outcome], outcomes_b)
b_seg$bar <- factor(rows_b[b_seg$row], rev(rows_b))
b_seg$part <- factor(parts_b[b_seg$part], rev(parts_b))
b_end <- b[c(which(b$row %in% c("supply", "order")), which(b$row == "total")), ]
b_end$row[b_end$row == "total"] <- "both"
b_end$facet <- factor(outcomes_b[b_end$outcome], outcomes_b)
b_end$bar <- factor(rows_b[b_end$row], rev(rows_b))
b_end$label <- sprintf(ifelse(b_end$outcome == "admissions", "+%.0f", "+%.1f"), b_end$mean / 1e3)

panel_b <- ggplot(b_seg, aes(mean / 1e3, bar)) +
  geom_col(aes(fill = part), width = 0.62, colour = "white", linewidth = 0.5) +
  geom_errorbar(data = b_end, aes(xmin = cri_lower / 1e3, xmax = cri_upper / 1e3), orientation = "y",
                width = 0.15, linewidth = 0.4, colour = "grey15") +
  geom_text(data = b_end, aes(x = cri_upper / 1e3, label = label), hjust = -0.25, size = 2.9,
            fontface = "bold", colour = "grey20") +
  facet_wrap(~facet, scales = "free_x") +
  scale_fill_manual(values = setNames(c(col_supply, col_order, col_both), parts_b),
                    breaks = unname(parts_b), name = NULL) +
  scale_x_continuous(expand = expansion(mult = c(0, 0.24))) +
  labs(x = NULL, y = NULL,
       title = "B  Each change costs lives; making both costs more than the two added together",
       subtitle = "2047 population, compared with the top-left programme in A") +
  fig_theme +
  theme(panel.grid.major.y = element_blank(), panel.spacing.x = unit(14, "pt"))

## ------------------------------------------------------------- panel C ----
outcomes_c <- c(infections = "Infections", admissions = "Hospital admissions", all_deaths = "Deaths")
settings_c <- c("C4 B1" = "2020 population", "C3 A2_central" = "2047, doses grow\nwith the population",
                "C2 C1" = "2047, same number of\ndoses as 2020-22")
c_data <- contrasts[contrasts$measure == "pct_change" & contrasts$outcome %in% names(outcomes_c) &
                      paste(contrasts$scenario_id, contrasts$reference_id) %in% names(settings_c), ]
stopifnot(nrow(c_data) == 9)
c_data$setting <- factor(settings_c[paste(c_data$scenario_id, c_data$reference_id)], rev(settings_c))
c_data$facet <- factor(outcomes_c[c_data$outcome], outcomes_c)

panel_c <- ggplot(c_data, aes(mean, setting)) +
  geom_vline(xintercept = 0, linewidth = 0.4, colour = "grey45") +
  geom_errorbar(aes(xmin = cri_lower, xmax = cri_upper), orientation = "y", width = 0,
                linewidth = 0.7, colour = col_order) +
  geom_point(size = 2.2, colour = col_order) +
  geom_text(aes(x = cri_upper, label = sprintf("%+.0f%%", mean)), hjust = -0.3, size = 2.9,
            fontface = "bold", colour = "grey20") +
  facet_wrap(~facet) +
  scale_x_continuous(limits = c(-20, 34), breaks = c(-10, 0, 10, 20),
                     labels = function(x) sprintf("%+d%%", as.integer(x)) %>% sub("+0%", "0", ., fixed = TRUE)) +
  scale_y_discrete(expand = expansion(add = 0.5)) +
  labs(x = "Change when ages 15-49 are vaccinated ahead of 50-69s", y = NULL,
       title = "C  The order matters most when doses are short: fewer infections, but more deaths",
       subtitle = "Same population and same number of doses; only the order changes. Points to the right of the line are worse.") +
  fig_theme +
  theme(panel.grid.major.y = element_blank(), panel.spacing.x = unit(14, "pt"))

## ---------------------------------------------- SI: order effect by age ----
supply_si <- c(order_under_scaled_supply = "Doses grow with the population",
               order_under_historic_supply = "Same number of doses as 2020-22")
si <- factorial[factorial$age_group %in% age_levels & factorial$effect %in% names(supply_si) &
                  factorial$outcome %in% c("admissions", "all_deaths"), ]
si$age_group <- factor(si$age_group, age_levels)
si$supply <- factor(supply_si[si$effect], supply_si)
si$facet <- factor(outcomes_c[si$outcome], outcomes_c)
panel_si <- ggplot(si, aes(age_group, mean / 1e3)) +
  geom_col(fill = col_order, width = 0.75) +
  geom_errorbar(aes(ymin = cri_lower / 1e3, ymax = cri_upper / 1e3), width = 0.25,
                linewidth = 0.35, colour = "grey15") +
  geom_hline(yintercept = 0, linewidth = 0.4, colour = "grey45") +
  facet_grid(facet ~ supply, scales = "free_y") +
  labs(x = "Age group (years)", y = "Change (thousands)",
       title = "Vaccinating ages 15-49 ahead of 50-69s: who gains and who loses",
       subtitle = "2047 population") +
  fig_theme +
  theme(panel.grid.major.x = element_blank(), axis.text.x = element_text(angle = 60, hjust = 1))

## ---------------------------------------------------------------- write ----
dir.create("panels", showWarnings = FALSE)
ggsave("panels/A_who_is_reached.png", panel_a, width = 7.2, height = 3.6, dpi = 300)
ggsave("panels/B_cost.png", panel_b, width = 7.2, height = 2.4, dpi = 300)
ggsave("panels/C_order.png", panel_c, width = 7.2, height = 2.4, dpi = 300)
ggsave("panels/D_order_by_age.png", panel_si, width = 7.2, height = 4.2, dpi = 300)

figure <- wrap_plots(panel_a, panel_b, panel_c, ncol = 1, heights = c(1.75, 1, 1.05))
ggsave("Supply_Versus_Allocation.png", figure, width = 7.2, height = 8.8, dpi = 300)
ggsave("Supply_Versus_Allocation.pdf", figure, width = 7.2, height = 8.8)

doses <- vapply(split(coverage, coverage$scenario_id), function(x) sum(x$mean * x$population), 1)
stat <- c("mean", "cri_lower", "cri_upper")
no_interval <- function(panel, item, outcome, mean) {
  data.frame(panel = panel, item = item, outcome = outcome, mean = mean, cri_lower = NA, cri_upper = NA)
}
write.csv(rbind(
  no_interval("A", paste(gsub("\n", " ", missed$supply), missed$order, sep = " | "),
              "people_not_reached", missed$people * 1e6),
  no_interval("A", paste(gsub("\n", " ", a$supply), a$order, a$age_group, sep = " | "),
              "first_dose_coverage", a$mean),
  no_interval("A", "Doses given, historic number relative to scaled", "ratio",
              doses[["C1"]] / doses[["A2_central"]]),
  data.frame(panel = "B", item = paste(b$row, b$part, sep = " | "), outcome = b$outcome, b[stat]),
  data.frame(panel = "C", item = gsub("\n", " ", c_data$setting), outcome = paste0(c_data$outcome, "_pct_change"), c_data[stat]),
  data.frame(panel = "SI", item = paste(si$supply, si$age_group, sep = " | "), outcome = si$outcome, si[stat])),
  "supply_versus_allocation_values.csv", row.names = FALSE)
