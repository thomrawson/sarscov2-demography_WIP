## Figure 1: motivation. England is ageing fast, and severe-disease risk climbs
## steeply with age.
##
## A) Population by age, 2020 baseline against the projection
## B) Per cent change by age
## C) Total change by NHS region (map)
## D) Hospitalisation and death risk per infection by age, full width
##
## A, B and D each carry their own age labels: co-authors found a shared axis
## unclear.
##
## Panels A-C rebuild the submitted Fig. 1 and keep its palette and theme.
## No vaccine panel, decomposition result or design schematic belongs here: see
## docs/writing_notes.md, "Fig. 1 is motivation only".

## PROPOSED CAPTION
## Figure 1: England's population is ageing, and the risk of severe COVID-19
## rises steeply with age. (A) Population of England by age group in mid-2020
## and in the 2047 central projection. (B) Percentage change in population
## between 2020 and 2047, by age group. (C) Percentage change in total
## population between 2020 and 2047, by NHS region. (D) Risk of hospital
## admission and of death in any setting per SARS-CoV-2 infection, by age group,
## on a logarithmic scale, estimated from the fitted model in the 2020
## population. Risks are cumulative admissions or deaths divided by cumulative
## infections up to 24 February 2022. They are therefore averaged over all
## variants that circulated and over the vaccination people had received, and
## are not the risks for any single variant or for an unvaccinated population.
## Lines show means and shaded ribbons 95% intervals across 2,000 simulations;
## percentages label the 80+ group. Grey bands in A, B and D mark ages 75 and
## over. Population data: Office for National Statistics mid-2020 estimates and
## 2022-based projections.

## The baseline population is sircovid's, which is ONS mid-2020 taken from
## CCG-level estimates (sircovid NEWS 0.11.23, 0.11.32). The registry's
## population_year = 2019 is a mislabel kept for dependency matching only, so
## the displayed year comes from here and never from that parameter.
BASELINE_YEAR <- 2020

age_levels <- c("0-4", "5-9", "10-14", "15-19", "20-24", "25-29", "30-34",
                "35-39", "40-44", "45-49", "50-54", "55-59", "60-64", "65-69",
                "70-74", "75-79", "80+")

## House palette, as the submitted Fig. 1: ColorBrewer Dark2 green/orange for
## the two populations, Lancet blue/red for the direction of change.
lancet_cols <- ggsci::pal_lancet("lanonc")(8)
col_baseline <- "#1b9e77"
col_proj     <- "#d95f02"
diff_cols    <- c(`TRUE` = lancet_cols[1], `FALSE` = "#b80c24") # crimson, clear of A's orange

## Light band behind ages 75+ in A, B and D: the fastest-growing ages are also
## the highest-risk ones. Drawn first, so it sits behind the data.
## ymin must be 0, not -Inf, on a log axis: log10(-Inf) is NaN and is dropped.
band_75 <- function(ymin = -Inf) {
  annotate("rect", xmin = 15.5, xmax = Inf, ymin = ymin, ymax = Inf,
           fill = "grey50", alpha = 0.13)
}

my_theme <- theme_minimal(base_size = 14) +
  theme(
    plot.title = element_text(size = 16, face = "bold", margin = margin(b = 6)),
    plot.subtitle = element_text(size = 13, margin = margin(b = 6)),
    axis.title = element_text(size = 14),
    axis.text = element_text(size = 12),
    axis.title.y = element_text(size = 16),
    axis.text.y = element_text(size = 14),
    legend.title = element_text(size = 13),
    legend.text = element_text(size = 12),
    panel.grid.minor = element_blank(),
    panel.grid.major.x = element_blank(),
    panel.grid.major.y = element_line(color = "gray90"),
    plot.margin = margin(t = 6, r = 8, b = 6, l = 8))

## ---------------------------------------------------------------- population
proj <- readRDS("ONS_population_projections.rds")
stopifnot(population_assumptions %in% proj$scenario)
proj <- proj[proj$scenario == population_assumptions &
               proj$year == population_year, ]
stopifnot(nrow(proj) > 0)

age_cols <- grep("[0-9]", colnames(proj), value = TRUE)
stopifnot(identical(age_cols, age_levels))

regions <- sircovid::regions("england")
baseline <- vapply(regions, function(r) sircovid:::sircovid_population(r)[1:17],
                   numeric(17))

pop <- data.frame(
  region = rep(c(regions, "england"), each = 17),
  age_group = factor(rep(age_levels, length(regions) + 1), levels = age_levels),
  baseline = c(as.vector(baseline), rowSums(baseline)))

p <- as.matrix(proj[match(regions, proj$AREA), age_cols])
mode(p) <- "numeric"
pop$projection <- c(as.vector(t(p)), colSums(p))
stopifnot(!anyNA(pop$projection))

pop$diff <- pop$projection - pop$baseline
pop$pct_change <- 100 * pop$diff / pop$baseline
write.csv(pop, "fig1_population.csv", row.names = FALSE)

eng <- pop[pop$region == "england", ]
lab_baseline <- sprintf("%s baseline", BASELINE_YEAR)
lab_proj <- sprintf("%s central projection", population_year)

long <- rbind(
  data.frame(age_group = eng$age_group, series = lab_baseline,
             value = eng$baseline),
  data.frame(age_group = eng$age_group, series = lab_proj,
             value = eng$projection))
long$series <- factor(long$series, levels = c(lab_baseline, lab_proj))

pA <- ggplot(long, aes(age_group, value / 1e6, fill = series)) +
  scale_x_discrete(expand = c(0, 0)) +
  band_75() +
  geom_col(position = position_dodge(width = 0.8), width = 0.86, colour = NA) +
  scale_fill_manual(values = setNames(c(col_baseline, col_proj),
                                      c(lab_baseline, lab_proj))) +
  scale_y_continuous(labels = label_number(accuracy = 1, suffix = "M"),
                     expand = expansion(mult = c(0, 0.06))) +
  labs(title = "A)   Population by age group - England",
       x = NULL, y = "Population (millions)",
       fill = NULL) +
  my_theme +
  theme(legend.position = c(0.01, 1),
        legend.justification = c(0, 1),
        legend.direction = "horizontal",
        legend.background = element_rect(fill = "white", colour = NA),
        axis.text.x = element_text(angle = 45, hjust = 1))

## Direct labels on the two bars that carry the message, not on all 17.
top <- eng[eng$age_group %in% c("75-79", "80+"), ]
pB <- ggplot(eng, aes(age_group, pct_change, fill = pct_change > 0)) +
  scale_x_discrete(expand = c(0, 0)) +
  band_75() +
  geom_col(width = 0.86, colour = NA) +
  geom_hline(yintercept = 0, colour = "black", linewidth = 0.4) +
  geom_text(data = top, aes(label = sprintf("%+.0f%%", pct_change)),
            vjust = -0.45, size = 4, fontface = "bold", colour = "grey15") +
  scale_fill_manual(values = diff_cols, guide = "none") +
  scale_y_continuous(labels = function(x) paste0(x, "%"),
                     expand = expansion(mult = c(0.04, 0.14))) +
  labs(title = sprintf("B)   Population %% change from %s to %s - England",
                       BASELINE_YEAR, population_year),
       x = NULL, y = "Difference (%)") +
  my_theme +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))

## ---------------------------------------------------------------------- map
totals <- pop[pop$region %in% regions, ]
totals <- aggregate(cbind(baseline, projection) ~ region, totals, sum)
totals$pct_change <- 100 * (totals$projection - totals$baseline) /
  totals$baseline

shp <- sf::st_read("NHS_region_shp_files/NHSER_DEC_2023_EN_BGC.shp",
                   quiet = TRUE)
shp$region <- gsub(" ", "_", tolower(shp$NHSER23NM))
stopifnot(all(totals$region %in% shp$region))
shp <- merge(shp, totals, by = "region")

pts <- sf::st_coordinates(sf::st_point_on_surface(shp))
lab <- data.frame(X = pts[, 1], Y = pts[, 2], region = shp$region,
                  pct_change = shp$pct_change)
lab$X[lab$region == "london"] <- lab$X[lab$region == "london"] + 14000
lab$X[lab$region == "south_east"] <- lab$X[lab$region == "south_east"] - 12000
lab$Y[lab$region == "south_east"] <- lab$Y[lab$region == "south_east"] - 16000

## Every region grows, so the map uses one hue. Each region is labelled with its
## value, so there is no colour legend.
pC <- ggplot(shp) +
  geom_sf(aes(fill = pct_change / 100), colour = "grey30", linewidth = 0.3) +
  geom_label(data = lab, aes(X, Y, label = sprintf("%.1f%%", pct_change)),
             size = 4, fontface = "bold", label.size = 0.3,
             label.r = unit(0.25, "lines"), fill = "white",
             colour = "#4a4a4a") +
  scale_fill_gradient(low = "#f5dfc6", high = "#c4803f", guide = "none") +
  coord_sf(datum = NA, expand = FALSE) +
  labs(title = "C)   Total population change by NHS region",
       x = NULL, y = NULL) +
  my_theme +
  theme(panel.grid.major.y = element_blank(),
        axis.text = element_blank(),
        axis.title = element_blank())

## ---------------------------------------- panel D: severe risk per infection
## Realised risk in A1 (2020 population, observed rollout): cumulative outcome
## divided by cumulative infections, within each draw, England. It is a RISK PER
## INFECTION, not a share of outcomes by age: a share would already contain the
## population age structure.
##
## RISK_PERIOD "total" averages over variants and over the vaccination people
## actually had, so it is not the risk in an unvaccinated population. It is the
## same definition Module E's severity profiles are scaled against
## (severity_profiles.R). "pre_delta" is written to the CSV for comparison.
RISK_PERIOD <- "total"
risk_labels <- c(admissions = "Hospital admission",
                 all_deaths = "Death (any setting)")

a1 <- readRDS("a1_per_draw_summary.rds")
stopifnot(identical(unique(a1$scenario_id), "A1"))
a1 <- a1[a1$region == "england" & a1$age_group %in% age_levels &
           a1$period %in% c("total", "pre_delta"), ]
keys <- c("iteration", "period", "age_group")
inf <- a1[a1$outcome == "infections", c(keys, "value")]
names(inf)[4] <- "infections"
sev <- a1[a1$outcome %in% names(risk_labels), c(keys, "outcome", "value")]
risk <- merge(sev, inf, by = keys)
stopifnot(nrow(risk) == nrow(sev), risk$infections > 0)
risk$risk <- risk$value / risk$infections

risk <- risk %>%
  group_by(period, outcome, age_group) %>%
  summarise(mean = mean(risk), lower = quantile(risk, 0.025, names = FALSE),
            upper = quantile(risk, 0.975, names = FALSE), n_draws = n(),
            .groups = "drop") %>%
  mutate(age_group = factor(age_group, levels = age_levels)) %>%
  arrange(period, outcome, age_group)
stopifnot(risk$n_draws == param_iterations, nrow(risk) == 2 * 2 * 17)
write.csv(risk, "fig1_risk_per_infection.csv", row.names = FALSE)

risk_plot <- risk[risk$period == RISK_PERIOD, ]
risk_plot$outcome <- factor(risk_labels[risk_plot$outcome],
                            levels = unname(risk_labels))
## Lancet teal and purple: blue and red already mean direction of change in B
risk_cols <- setNames(lancet_cols[c(4, 5)], unname(risk_labels))

pD <- ggplot(risk_plot, aes(age_group, mean, colour = outcome,
                            fill = outcome, group = outcome)) +
  scale_x_discrete(expand = expansion(add = c(0.43, 0.85))) +
  band_75(ymin = 0) +
  geom_ribbon(aes(ymin = lower, ymax = upper), alpha = 0.2, colour = NA) +
  geom_line(linewidth = 0.9) +
  geom_point(size = 2.2) +
  geom_text(data = risk_plot[risk_plot$age_group == "80+", ],
            aes(y = mean * ifelse(outcome == risk_labels[["admissions"]],
                                  1.35, 0.74), # spread so they do not overlap
                label = sprintf("%.1f%%", 100 * mean)), hjust = 0,
            nudge_x = 0.13, size = 5.2, fontface = "bold",
            show.legend = FALSE) +
  scale_colour_manual(values = risk_cols) +
  scale_fill_manual(values = risk_cols) +
  scale_y_log10(breaks = 10^(-5:0),
                labels = c("0.001%", "0.01%", "0.1%", "1%", "10%", "100%"),
                expand = expansion(mult = c(0.02, 0.08))) +
  labs(title = "D)   Severe disease risk per infection by age - England, 2020 baseline",
       x = "Age group", y = "Risk (log scale)", colour = NULL, fill = NULL) +
  my_theme +
  theme(axis.text.x = element_text(angle = 45, hjust = 1),
        legend.text = element_text(size = 14.5),
        legend.position = c(0.02, 0.98),
        legend.justification = c(0, 1),
        legend.background = element_rect(fill = alpha("white", 0.85),
                                         colour = NA))

## -------------------------------------------------------------------- stitch
dir.create("panels", showWarnings = FALSE)
ggsave("panels/Fig1A_population_by_age.png", pA, width = 9, height = 5,
       dpi = 320)
ggsave("panels/Fig1B_pct_change_by_age.png", pB, width = 9, height = 4,
       dpi = 320)
ggsave("panels/Fig1C_regional_map.png", pC, width = 7, height = 8, dpi = 320)
ggsave("panels/Fig1D_risk_per_infection.png", pD, width = 13, height = 4.5,
       dpi = 320)

top <- ((pA / pB + plot_layout(heights = c(2, 1.6))) | pC) +
  plot_layout(widths = c(1.22, 1))
fig1 <- (top / pD) + plot_layout(heights = c(2.5, 1.1)) &
  theme(plot.background = element_rect(fill = "white", colour = NA))

ggsave("Fig1.png", fig1, width = 16, height = 12.5, dpi = 300)
ggsave("Fig1.pdf", fig1, width = 16, height = 12.5)

message(sprintf("Fig 1: %s baseline %.2fM, %s projection %.2fM (%+.1f%%)",
                BASELINE_YEAR, sum(eng$baseline) / 1e6, population_year,
                sum(eng$projection) / 1e6,
                100 * (sum(eng$projection) - sum(eng$baseline)) /
                  sum(eng$baseline)))
