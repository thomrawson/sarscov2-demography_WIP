## Figure 5: the ageing effect under each alternative assumption (D-013).
##
## A) Deaths per person, 2047 relative to 2020
## B) Hospital admissions per person, 2047 relative to 2020
## C) Total deaths in each row's own 2020 and 2047 runs
##
## Every contrast is against the scenario's same-rule reference: the 2020
## population, vaccinated oldest first. One assumption changes at a time;
## combinations were not run, so never write "under every assumption".
##
## CAPTION (numbers in [ ] are in fig5_values.csv, panel "caption"; recheck them if
## 07 or 08 is re-run)
## Figure 5: The effect of an older population holds under each alternative
## assumption tested. Deaths and hospital admissions in England's projected 2047
## population compared with the 2020 population, to 24 February 2022, when one
## assumption at a time is changed; combinations were not tested. (A, B) Deaths (A)
## and hospital admissions (B) per person in 2047 relative to 2020. Points are means
## and lines are 95% credible intervals over 2,000 paired simulations; the solid line
## marks no change and the dashed line the main estimate. The main estimate of [1.44]
## for deaths per person corresponds to [1.64] times as many deaths in total, in a
## population [14%] larger. (C) Mean total deaths in 2020 and 2047, with the
## difference shown. Contact patterns: the main estimate uses a survey from 2005-06;
## the alternatives use a 2024-25 survey, with either all reported contacts or only
## those reported individually, scaled to give the same reproduction number in 2020.
## Oldest age group: severity at ages 80 and over is raised to reflect more people at
## the oldest ages in 2047. Pathogen: illustrative profiles, not reconstructions of
## real pathogens. Children (ages 0-19) are more susceptible to infection; children
## are more and adults aged 50 and over less susceptible; or the risk of hospital
## admission follows an influenza-like pattern by age. Future population: alternative
## Office for National Statistics projections, with population growth since 2020 in
## brackets. Changes to contact patterns and the pathogen apply to both years; changes
## to the oldest age group and future population apply to 2047 only. All simulations
## keep the historical timing of restrictions and variants, vaccinate oldest first
## and, in 2047, increase vaccine doses in line with population growth. Deaths are in
## any setting.

## %s takes the population growth, calculated below. E3U is in the SI table only.
rows <- read.csv(text = '
group,label,id,ref
Main estimate,As Figs 2-4 (%s people),A2_central,B1
Contact patterns,"2024-25 survey, all contacts",D1_2047,D1_2020_jcvi
Contact patterns,"2024-25 survey, individual contacts only",D1A_2047,D1A_2020_jcvi
Oldest age group,Higher severity as the 80+ group ages,E1,B1
Pathogen,Children more susceptible,E4_2047,E4_2020_jcvi
Pathogen,"Children more, adults 50+ less susceptible",E2_2047,E2_2020_jcvi
Pathogen,Influenza-like admission risk by age,E3_2047,E3_2020_jcvi
Future population,Low migration (%s people),A4_low_central,B1
Future population,High migration (%s people),A4_high_central,B1
Future population,Older age structure (%s people),G1,B1
Future population,Younger age structure (%s people),G2,B1
SI only,"Influenza-like admission risk by age, not adjusted for influenza attack rates",E3U_2047,E3U_2020_jcvi
', stringsAsFactors = FALSE)
outcomes <- c("infections", "admissions", "all_deaths")
est <- c("mean", "cri_lower", "cri_upper")

lancet_cols <- ggsci::pal_lancet("lanonc")(8)
col_admissions <- lancet_cols[4] # teal and purple as Figs 1-3
col_deaths <- lancet_cols[5]
year_cols <- c(`2020` = "#1b9e77", `2047` = "#d95f02") # as Figs 1-2

## As Figs 1-4
my_theme <- theme_minimal(base_size = 14) +
  theme(plot.title = element_text(size = 16, face = "bold", margin = margin(b = 6)),
        axis.title = element_text(size = 14), axis.text = element_text(size = 12),
        axis.text.y = element_blank(), legend.position = "none",
        panel.grid.minor = element_blank(), panel.grid.major = element_line(color = "gray90"),
        plot.title.position = "plot", plot.margin = margin(t = 8, r = 12, b = 8, l = 8))

## ------------------------------------------------------------------- inputs
h <- read.csv("headline_contrasts.csv", stringsAsFactors = FALSE)
stopifnot(all(h$region == "england"), all(h$period == "total"), all(h$age_group == "all"))
## One value per row of the figure, in order, against its same-rule reference
contrast <- function(outcome, measure, r = rows) {
  k <- match(paste(r$id, r$ref, outcome, measure),
             paste(h$scenario_id, h$reference_id, h$outcome, h$measure))
  stopifnot(!anyNA(k), h$is_same_rule[k], !anyNA(h[k, est]))
  data.frame(h[k, est], row.names = NULL)
}

s <- read.csv("scenario_summaries.csv", stringsAsFactors = FALSE)
s <- s[s$region == "england" & s$period == "total" & s$age_group == "all" &
         s$measure == "value" & s$outcome == "all_deaths", ]
deaths_in <- function(id) {
  k <- match(id, s$scenario_id)
  stopifnot(!anyNA(k))
  data.frame(s[k, est], row.names = NULL)
}

b <- read.csv("headline_static_benchmark.csv", stringsAsFactors = FALSE)
b <- b[b$region == "england" & b$period == "total" & b$age_group == "all", ]
benchmark <- function(outcome, measure) {
  k <- match(paste(rows$id, rows$ref, outcome, measure),
             paste(b$scenario_id, b$reference_id, b$outcome, b$measure))
  stopifnot(!anyNA(k), !anyNA(b[k, est]))
  data.frame(b[k, est], row.names = NULL)
}
## 07 and 08 must agree on the simulated excess, or they read different runs
for (o in outcomes) {
  stopifnot(isTRUE(all.equal(benchmark(o, "simulated_excess")$mean, contrast(o, "difference")$mean)))
}

population <- read.csv("coverage_summary.csv", stringsAsFactors = FALSE)
population <- population[population$region == "england" & population$dose == 1, ]
stopifnot(!"all" %in% population$age_group)
population <- tapply(population$population, population$scenario_id, sum)
rows$growth <- 100 * (as.numeric(population[rows$id]) / as.numeric(population[rows$ref]) - 1)
has_growth <- grepl("%s", rows$label, fixed = TRUE)
rows$label[has_growth] <- mapply(sprintf, rows$label[has_growth], sprintf("%+.0f%%", rows$growth[has_growth]))
## Rows without a growth label have the main estimate's population
stopifnot(!anyNA(rows$growth), abs(rows$growth[!has_growth] - rows$growth[1]) < 1e-6)

## -------------------------------------------------------------- shared rows
## Each group takes one line for its heading, one per row, and a small gap
shown <- rows[rows$group != "SI only", ]
new_group <- !duplicated(shown$group)
shown$y <- -(seq_len(nrow(shown)) + 1.3 * cumsum(new_group))
shown$main <- shown$id == "A2_central"
headings <- data.frame(group = shown$group[new_group], y = shown$y[new_group] + 1)
y_scale <- scale_y_continuous(limits = c(min(shown$y) - 0.6, max(headings$y) + 0.5),
                              breaks = shown$y, expand = c(0, 0))
p_labels <- ggplot(shown, aes(0, y)) +
  geom_text(data = headings, aes(label = group), hjust = 0, size = 5.2, fontface = "bold") +
  geom_text(aes(x = 0.035, label = label), hjust = 0, size = 4.9, colour = "grey15") +
  scale_x_continuous(limits = c(0, 1), expand = c(0, 0)) + y_scale +
  coord_cartesian(clip = "off") + theme_void() +
  theme(plot.margin = margin(t = 8, r = 0, b = 8, l = 8))

## ---------------------------------------------------- A and B: per person
## The two panels share one scale
ratio_panel <- function(outcome, colour, title) {
  d <- cbind(shown[c("id", "ref", "y", "main")], contrast(outcome, "ratio_per_100k", shown))
  stopifnot(d$cri_lower > 0.95, d$cri_upper < 1.8)
  p <- ggplot(d, aes(mean, y)) +
    geom_vline(xintercept = 1, colour = "black", linewidth = 0.5) +
    geom_vline(xintercept = d$mean[d$main], colour = "grey40", linetype = "dashed", linewidth = 0.5) +
    geom_linerange(aes(xmin = cri_lower, xmax = cri_upper), orientation = "y", colour = colour,
                   linewidth = 1.1, lineend = "butt") +
    geom_point(aes(shape = main, size = main), colour = colour, fill = colour, stroke = 0) +
    geom_label(aes(x = 1.94, label = sprintf("%.2f", mean), fontface = ifelse(main, "bold", "plain")),
               hjust = 1, size = 4.9, colour = "grey15", fill = "white", linewidth = 0) +
    scale_shape_manual(values = c(`FALSE` = 21, `TRUE` = 23)) +
    scale_size_manual(values = c(`FALSE` = 3.8, `TRUE` = 5.6)) +
    scale_x_continuous(limits = c(0.95, 1.94), breaks = seq(1, 1.8, 0.2), expand = c(0, 0)) + y_scale +
    labs(x = "2047 relative to 2020 (ratio)", y = NULL, title = title) +
    my_theme
  list(plot = p, data = d)
}
A <- ratio_panel("all_deaths", col_deaths, "A  Deaths per person")
B <- ratio_panel("admissions", col_admissions, "B  Admissions per person")

## --------------------------------------------------------- C: total deaths
deaths <- cbind(shown[c("id", "ref", "y", "main")], d2020 = deaths_in(shown$ref)$mean / 1e3,
                d2047 = deaths_in(shown$id)$mean / 1e3,
                extra = contrast("all_deaths", "difference", shown)$mean / 1e3)
stopifnot(isTRUE(all.equal(deaths$d2047 - deaths$d2020, deaths$extra)))
points_c <- rbind(data.frame(y = deaths$y, year = "2047", deaths = deaths$d2047),
                  data.frame(y = deaths$y, year = "2020", deaths = deaths$d2020))
pC <- ggplot(points_c, aes(deaths, y)) +
  geom_segment(data = deaths, aes(x = d2020, xend = d2047, yend = y), colour = "grey55", linewidth = 0.9) +
  geom_point(aes(fill = year, shape = year), size = 3.8, colour = "white", stroke = 0.6) +
  geom_label(data = deaths, aes(x = 325, label = sprintf("%+.0f", extra),
                                fontface = ifelse(main, "bold", "plain")),
             hjust = 1, size = 4.9, colour = "grey15", fill = "white", linewidth = 0) +
  scale_fill_manual(values = year_cols) +
  scale_shape_manual(values = c(`2020` = 21, `2047` = 22)) +
  scale_x_continuous(limits = c(0, 325), breaks = seq(0, 250, 50), expand = c(0, 0)) + y_scale +
  labs(x = "Deaths (thousands)", y = NULL, title = "C  Total deaths", fill = NULL, shape = NULL) +
  my_theme +
  theme(legend.position = "inside", legend.position.inside = c(0.01, 1), legend.justification = c(0, 1),
        legend.direction = "horizontal", legend.text = element_text(size = 13),
        legend.margin = margin(0, 0, 0, 0), legend.key.spacing.x = unit(8, "pt")) +
  guides(fill = guide_legend(override.aes = list(size = 4.2)))

## ---------------------------------------------------------------- SI table
text_of <- function(x, digits, unit = 1) {
  f <- function(v) {
    v <- formatC(v / unit, format = "f", digits = digits, big.mark = ",")
    sub("^-(0\\.?0*)$", "\\1", v)
  }
  sprintf("%s (%s to %s)", f(x$mean), f(x$cri_lower), f(x$cri_upper))
}
write.csv(data.frame(
  group = rows$group, assumption = rows$label, scenario_2047 = rows$id, reference_2020 = rows$ref,
  population_growth = sprintf("%+.0f%%", rows$growth),
  infections_total_ratio = text_of(contrast("infections", "ratio"), 2),
  infections_per_person_ratio = text_of(contrast("infections", "ratio_per_100k"), 2),
  admissions_total_ratio = text_of(contrast("admissions", "ratio"), 2),
  admissions_per_person_ratio = text_of(contrast("admissions", "ratio_per_100k"), 2),
  deaths_total_ratio = text_of(contrast("all_deaths", "ratio"), 2),
  deaths_per_person_ratio = text_of(contrast("all_deaths", "ratio_per_100k"), 2),
  extra_admissions_thousands = text_of(contrast("admissions", "difference"), 1, 1e3),
  extra_deaths_thousands = text_of(contrast("all_deaths", "difference"), 1, 1e3),
  dynamic_share_admissions_pct = text_of(benchmark("admissions", "dynamic_share"), 0),
  dynamic_share_deaths_pct = text_of(benchmark("all_deaths", "dynamic_share"), 0)),
  "SI_table_robustness.csv", row.names = FALSE)

## ------------------------------------------------------------------- values
value_rows <- function(panel, id, ref, outcome, measure, x) {
  cbind(data.frame(panel = panel, scenario_id = id, reference_id = ref, outcome = outcome, measure = measure), x[est])
}
no_interval <- function(m) data.frame(mean = m, cri_lower = NA, cri_upper = NA)
main <- rows[1, ]
write.csv(rbind(
  value_rows("caption", main$id, main$ref, "all_deaths", "ratio_per_100k", contrast("all_deaths", "ratio_per_100k", main)),
  value_rows("caption", main$id, main$ref, "all_deaths", "ratio", contrast("all_deaths", "ratio", main)),
  value_rows("caption", main$id, main$ref, "population", "growth_pct", no_interval(main$growth)),
  value_rows("caption", "", "", "paired simulations", "count", no_interval(param_iterations)),
  value_rows("labels", shown$id, shown$ref, "population", "growth_pct", no_interval(shown$growth)),
  value_rows("A", shown$id, shown$ref, "all_deaths", "ratio_per_100k", A$data),
  value_rows("B", shown$id, shown$ref, "admissions", "ratio_per_100k", B$data),
  value_rows("C", shown$ref, "", "all_deaths", "value, 2020", deaths_in(shown$ref)),
  value_rows("C", shown$id, "", "all_deaths", "value, 2047", deaths_in(shown$id)),
  value_rows("C", shown$id, shown$ref, "all_deaths", "difference", contrast("all_deaths", "difference", shown))),
  "fig5_values.csv", row.names = FALSE, na = "")

## ------------------------------------------------------------------- stitch
white <- theme(plot.background = element_rect(fill = "white", colour = NA))
dir.create("panels", showWarnings = FALSE)
save_panel <- function(name, p) {
  ggsave(file.path("panels", paste0(name, ".png")), p_labels + p + plot_layout(widths = c(0.85, 1)) & white,
         width = 9, height = 7.5, dpi = 320)
}
save_panel("Fig5A_deaths_per_person", A$plot)
save_panel("Fig5B_admissions_per_person", B$plot)
save_panel("Fig5C_total_deaths", pC)
fig5 <- p_labels + A$plot + B$plot + pC + plot_layout(nrow = 1, widths = c(1.12, 1, 1, 1.1)) & white
ggsave("Fig5.png", fig5, width = 16, height = 7.5, dpi = 300)
ggsave("Fig5.pdf", fig5, width = 16, height = 7.5)
