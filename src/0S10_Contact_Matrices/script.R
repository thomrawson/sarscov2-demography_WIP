## Supplementary figure: contact patterns in the 2020 and 2047 populations.
##
## A, B) POLYMOD in 2020 and 2047 (B1 and A2_central)
## C, D) Reconnect, all contacts, scaled, in 2020 and 2047 (D1_2020_jcvi, D1_2047)
## E)    Total contact rate per person by age, for each matrix
##
## The model's matrix m is a rate per pair of people, by region. The contact rate of
## one person aged i with everyone aged j is m[i, j] x population[j].
##
## England is the average of the seven regional matrices, weighted by each region's
## total population in that year. The weights are the same for every age group, so ages
## 70-74, 75-79 and 80+, identical in POLYMOD within each region, stay identical.
##
## Reconnect is scaled so that the 2020 reproduction number matches POLYMOD's, so its
## values are not contacts per day. Never label the axis that way.
ages <- c("0-4", "5-9", "10-14", "15-19", "20-24", "25-29", "30-34", "35-39", "40-44",
          "45-49", "50-54", "55-59", "60-64", "65-69", "70-74", "75-79", "80+")
year_cols <- c(`2020` = "#1b9e77", `2047` = "#d95f02") # as Figs 1-5
rate_label <- "Contact rate per person (Reconnect scaled)"

## As Figs 1-5, sized for 7 inches
my_theme <- theme_minimal(base_size = 8) +
  theme(plot.title = element_text(size = 9, face = "bold", margin = margin(b = 3)),
        axis.title = element_text(size = 8), axis.text = element_text(size = 7),
        legend.title = element_text(size = 7.5), legend.text = element_text(size = 7),
        panel.grid.minor = element_blank(), panel.grid.major = element_line(color = "gray90"),
        plot.title.position = "plot", plot.margin = margin(t = 4, r = 6, b = 4, l = 4))

sets <- data.frame(id = c("polymod_2020", "polymod_2047", "reconnect_2020", "reconnect_2047"),
                   survey = rep(c("POLYMOD", "Reconnect"), each = 2),
                   year = rep(c("2020", "2047"), 2), stringsAsFactors = FALSE)
england <- lapply(setNames(sets$id, sets$id), function(id) {
  x <- readRDS(file.path("matrices", paste0(id, ".rds")))
  total <- vapply(x, function(r) sum(r$population), numeric(1))
  Reduce(`+`, Map(function(r, w) w * sweep(r$matrix[1:17, 1:17], 2, r$population, `*`),
                  x, total / sum(total)))
})

cells <- do.call(rbind, lapply(seq_len(nrow(sets)), function(k) {
  data.frame(sets[k, c("survey", "year")], age = rep(ages, 17), contact_age = rep(ages, each = 17),
             contact_rate = c(england[[sets$id[k]]]), row.names = NULL)
}))
totals <- aggregate(contact_rate ~ survey + year + age, cells, sum)
## The copied 70+ rate in POLYMOD, which panel E is there to show
for (y in c("2020", "2047")) {
  v <- totals$contact_rate[totals$survey == "POLYMOD" & totals$year == y &
                             totals$age %in% c("70-74", "75-79", "80+")]
  stopifnot(length(v) == 3, max(v) - min(v) < 1e-10)
}
stopifnot(!anyNA(cells), nrow(cells) == 4 * 17^2, nrow(totals) == 4 * 17)
cells$age <- factor(cells$age, ages)
cells$contact_age <- factor(cells$contact_age, ages)
totals$age <- factor(totals$age, ages)
totals <- totals[order(totals$survey, totals$year, totals$age), ]
write.csv(cells, "contact_matrices_values.csv", row.names = FALSE)
write.csv(totals, "contact_rate_by_age_values.csv", row.names = FALSE)

every_other <- ages[seq(1, 17, 2)]
heat <- function(k, tag) {
  d <- cells[cells$survey == sets$survey[k] & cells$year == sets$year[k], ]
  ggplot(d, aes(age, contact_age, fill = contact_rate)) +
    geom_tile() +
    scale_fill_gradientn(rate_label, colours = c("#f7fbff", "#c6dbef", "#6baed6", "#2171b5", "#08306b"),
                         limits = c(0, max(cells$contact_rate)), trans = "sqrt",
                         breaks = c(0.1, 0.5, 1, 2, 4, 6),
                         guide = guide_colourbar(display = "rectangles", nbin = 200)) +
    scale_x_discrete(breaks = every_other) + scale_y_discrete(breaks = every_other) +
    coord_cartesian(expand = FALSE) +
    labs(title = sprintf("%s) %s, %s", tag, sets$survey[k], sets$year[k]),
         x = "Age", y = "Age of contact") +
    my_theme + theme(panel.grid = element_blank(), axis.title.y = element_text(margin = margin(r = 6)),
                     axis.text.x = element_text(angle = 45, hjust = 1))
}
maps <- wrap_plots(heat(1, "A"), heat(2, "B"), heat(3, "C"), heat(4, "D"), ncol = 2) +
  plot_layout(guides = "collect") &
  theme(legend.position = "bottom", legend.key.width = unit(1.4, "cm"),
        legend.key.height = unit(0.25, "cm"), legend.title.position = "top")

pE <- ggplot(totals, aes(age, contact_rate, colour = year, linetype = survey, shape = survey,
                         group = interaction(year, survey))) +
  geom_line(linewidth = 0.6) + geom_point(size = 1.4) +
  scale_colour_manual("Population", values = year_cols) +
  scale_linetype_manual("Survey", values = c(POLYMOD = "solid", Reconnect = "22")) +
  scale_shape_manual("Survey", values = c(POLYMOD = 16, Reconnect = 17)) +
  scale_y_continuous(limits = c(0, NA), expand = expansion(mult = c(0, 0.05))) +
  labs(title = "E) All contacts, by age", x = "Age", y = "Contact rate per person\n(Reconnect scaled)") +
  my_theme + theme(legend.position = "right", legend.key.width = unit(0.8, "cm"),
                   axis.text.x = element_text(angle = 45, hjust = 1),
                   plot.title = element_text(margin = margin(b = 7)))

fig <- wrap_elements(full = maps) / pE + plot_layout(heights = c(3.6, 1))
ggsave("Contact_Matrices.pdf", fig, width = 7, height = 8.8)
ggsave("Contact_Matrices.png", fig, width = 7, height = 8.8, dpi = 300)
