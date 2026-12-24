## Supplementary figure: first-dose coverage over time by age group in the 2020
## population, in the rollout as it took place (A1) and under the allocation procedure
## given the same number of doses each day (B1).
##
## Doses given in the simulations, from 05_combine_vaccinations. Means only: 05 keeps the
## first 100 iterations, which use neighbouring posterior rows, so an interval from them
## would be too narrow.
##
## Ages 0-4 and 5-9 are left out: nobody aged 0-4 is vaccinated, and under 0.5% of 5-9s.
ages <- c("10-14", "15-19", "20-24", "25-29", "30-34", "35-39", "40-44", "45-49", "50-54",
          "55-59", "60-64", "65-69", "70-74", "75-79", "80+")
lines <- c(rollout = "Rollout as it took place", procedure = "Allocation procedure")

read_run <- function(run) {
  x <- readRDS(file.path(run, "combined_vaccination_dataframe.rds"))
  x <- x[x$region == "england" & x$vaccine_strata == "Had 1st dose" & x$age_group %in% ages, ]
  data.frame(run = run, age_group = x$age_group, date = as.Date("2019-12-31") + x$time,
             coverage_pct = 100 * x$mean_cum_doses / x$population)
}
d <- do.call(rbind, lapply(names(lines), read_run))
stopifnot(!anyNA(d), !anyDuplicated(d[c("run", "age_group", "date")]))

## Final coverage against the per-draw coverage behind the main results. The small
## difference is mostly the last fraction of a day, which 05 does not include.
final <- d[d$date == max(d$date), ]
final$main_results_pct <- mapply(function(run, age) {
  v <- readRDS(file.path(run, "per_draw_coverage.rds"))
  100 * mean(v$coverage[v$region == "england" & v$dose == 1 & v$age_group == age])
}, final$run, final$age_group)
stopifnot(nrow(final) == 2 * length(ages),
          abs(final$coverage_pct - final$main_results_pct) < 0.2)

d <- d[d$date >= as.Date("2020-12-01"), ]
write.csv(d, "queue_validation_values.csv", row.names = FALSE)
write.csv(final, "queue_validation_final.csv", row.names = FALSE)

d$age_group <- factor(d$age_group, ages, ifelse(ages == "80+", "80 and over", ages))
d$run <- factor(lines[d$run], lines)
## Not the 2020/2047 colours: both lines are the 2020 population
fig <- ggplot(d, aes(date, coverage_pct, colour = run, linetype = run)) +
  geom_line(linewidth = 0.6) +
  facet_wrap(~age_group, ncol = 5) +
  scale_colour_manual(NULL, values = setNames(c("grey15", "#c07d10"), lines)) +
  scale_linetype_manual(NULL, values = setNames(c("solid", "42"), lines)) +
  scale_x_date(breaks = as.Date(c("2021-01-01", "2021-07-01", "2022-01-01")),
               date_labels = "%b\n%Y", expand = c(0.02, 0)) +
  scale_y_continuous(limits = c(0, 100), breaks = seq(0, 100, 25),
                     labels = function(x) paste0(x, "%"), expand = c(0, 0)) +
  labs(x = NULL, y = "First-dose coverage") +
  ## As Figs 1-5, sized for 7 inches
  theme_minimal(base_size = 8) +
  theme(strip.text = element_text(size = 8.5, face = "bold", hjust = 0),
        axis.title = element_text(size = 8), axis.text = element_text(size = 7),
        legend.position = "bottom", legend.text = element_text(size = 8),
        legend.key.width = unit(1, "cm"), panel.spacing = unit(0.35, "cm"),
        panel.grid.minor = element_blank(), panel.grid.major = element_line(color = "gray90"),
        plot.margin = margin(t = 4, r = 6, b = 4, l = 4))
ggsave("Queue_Validation.pdf", fig, width = 7, height = 5.2)
ggsave("Queue_Validation.png", fig, width = 7, height = 5.2, dpi = 300)
