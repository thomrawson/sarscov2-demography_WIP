## Supplementary figure: the epidemic over time in the 2020 reference (B1) and the main
## 2047 scenario (A2_central), England, per 100,000 people.
##
## A) Symptomatic infections  B) Hospital admissions  C) Deaths in any setting
## D) General beds occupied   E) Rt in the absence of immunity  F) Effective Rt
##
## A is SYMPTOMATIC infections: daily infections are not saved by 03. D is general beds
## only: the daily interval for general and ICU beds together is not saved.
## A-D are daily means and 95% intervals over the draws; E and F are weekly, from the
## England Rt of each draw.
ages <- c("0-4", "5-9", "10-14", "15-19", "20-24", "25-29", "30-34", "35-39", "40-44",
          "45-49", "50-54", "55-59", "60-64", "65-69", "70-74", "75-79", "80+")
year_cols <- c(`2020` = "#1b9e77", `2047` = "#d95f02") # as Figs 1-5
## Dates as in src/09_occupancy_at_interventions/interventions.csv
events <- data.frame(date = as.Date(c("2020-03-25", "2020-11-05", "2021-01-05", "2021-07-19")),
                     label = c("Lockdown 1", "Lockdown 2", "Lockdown 3", "Easing"))
x_range <- as.Date(c("2020-03-01", "2022-02-24"))

## As Figs 1-5, sized for 7 inches
my_theme <- theme_minimal(base_size = 8) +
  theme(plot.title = element_text(size = 9, face = "bold", margin = margin(b = 4)),
        axis.title = element_text(size = 8), axis.text = element_text(size = 7),
        legend.title = element_text(size = 8), legend.text = element_text(size = 8),
        panel.grid.minor = element_blank(), panel.grid.major = element_line(color = "gray90"),
        plot.title.position = "plot", plot.margin = margin(t = 4, r = 6, b = 4, l = 4))

panels <- list(symptomatic = "A) Symptomatic infections", admissions = "B) Hospital admissions",
            deaths = "C) Deaths in any setting", general = "D) General beds occupied",
            rt = quote(bold("E) ") * bolditalic(R)[bolditalic(t)] * bold(" in the absence of immunity")),
            rt_eff = quote(bold("F) Effective ") * bolditalic(R)[bolditalic(t)]))
daily <- c(symptomatic = "sympt_cases_inc", admissions = "total_hospitalisations",
           deaths = "D_inc", general = "general")
## The model's probability of symptoms by age
p_symptomatic <- c(0.25, 0.26875, 0.325, 0.41875, rep(0.55, 13))

runs <- c(`2020` = "B1", `2047` = "A2_central")
read_run <- function(year) {
  id <- runs[[year]]
  file <- function(f) readRDS(file.path("runs", id, f))
  cv <- file("per_draw_coverage.rds")
  stopifnot(identical(unique(cv$scenario_id), id))
  cv <- cv[cv$region == "england" & cv$dose == 1 & cv$iteration == 1, ]
  stopifnot(nrow(cv) == 17)
  population <- sum(cv$population)

  x <- file("combined_output_dataframe.rds")
  x <- x[x$region == "england", ]
  s <- do.call(rbind, lapply(names(daily), function(p) {
    d <- x[x$output_type == daily[[p]], ]
    data.frame(panel = p, date = as.Date("2019-12-31") + d$time,
               d[c("mean", "cri_lower", "cri_upper")] / population * 1e5)
  }))
  ## Daily means add up to the per-draw totals behind the main results
  pd <- file("per_draw_summary.rds")
  pd <- pd[pd$region == "england" & pd$period == "total", ]
  total <- function(o, a = "all") {
    v <- pd$value[pd$outcome == o & pd$age_group == a]
    stopifnot(length(v) == param_iterations)
    mean(v)
  }
  summed <- tapply(s$mean, s$panel, sum) * population / 1e5
  stopifnot(isTRUE(all.equal(summed[["admissions"]], total("admissions"))),
            isTRUE(all.equal(summed[["deaths"]], total("all_deaths"))))
  check <- data.frame(year = year, population = population, infections = total("infections"),
                      symptomatic = summed[["symptomatic"]],
                      symptomatic_expected = sum(vapply(ages, function(a) total("infections", a), 1) *
                                                   p_symptomatic))

  rt <- file("per_draw_rt_england.rds")
  stopifnot(length(unique(rt$iteration)) == param_iterations)
  r <- do.call(rbind, lapply(c(rt = "Rt_all", rt_eff = "eff_Rt_all"), function(v) {
    q <- do.call(rbind, tapply(rt[[v]], rt$day, function(z)
      c(mean(z), quantile(z, c(0.025, 0.975), names = FALSE)), simplify = FALSE))
    data.frame(panel = NA, date = as.Date("2019-12-31") + as.numeric(rownames(q)),
               mean = q[, 1], cri_lower = q[, 2], cri_upper = q[, 3])
  }))
  r$panel <- sub("\\..*$", "", rownames(r))
  list(series = cbind(year = year, rbind(s, r)), check = check)
}
out <- lapply(names(runs), read_run)
series <- do.call(rbind, lapply(out, `[[`, "series"))
stopifnot(!anyNA(series), setequal(series$panel, names(panels)))
write.csv(series, "epidemics_over_time_values.csv", row.names = FALSE)

## Symptomatic infections against infections by age x the probability of symptoms.
## They fall slightly short: people infected in the last days have no symptoms yet.
check <- do.call(rbind, lapply(out, `[[`, "check"))
check$observed_over_expected <- check$symptomatic / check$symptomatic_expected
ratio <- function(v) (v / check$population) / (v / check$population)[1]
check$per_person_ratio_symptomatic <- ratio(check$symptomatic)
check$per_person_ratio_infections <- ratio(check$infections)
stopifnot(check$observed_over_expected < 1, check$observed_over_expected > 0.98)
write.csv(check, "symptomatic_check.csv", row.names = FALSE)

shown <- series[series$date >= x_range[1] & series$date <= x_range[2], ]
plot_panel <- function(p, top = FALSE, bottom = FALSE) {
  d <- shown[shown$panel == p, ]
  is_rt <- p %in% c("rt", "rt_eff")
  g <- ggplot(d, aes(date, mean, colour = year, fill = year)) +
    geom_vline(xintercept = events$date, colour = "grey45", linewidth = 0.3, linetype = "22")
  if (is_rt) g <- g + geom_hline(yintercept = 1, colour = "black", linewidth = 0.3)
  ## The two years nearly coincide for Rt, so 2020 is a wider line underneath 2047
  width <- if (is_rt) c(`2020` = 1.3, `2047` = 0.45) else c(`2020` = 0.5, `2047` = 0.5)
  g <- g + geom_ribbon(aes(ymin = cri_lower, ymax = cri_upper), alpha = 0.25, colour = NA) +
    geom_line(aes(linewidth = year)) +
    scale_linewidth_manual(values = width, guide = "none") +
    scale_colour_manual("Population", values = year_cols) +
    scale_fill_manual("Population", values = year_cols) +
    scale_x_date(limits = x_range, date_breaks = "6 months", date_labels = "%b %Y",
                 expand = c(0, 0)) +
    scale_y_continuous(limits = c(0, NA), breaks = if (is_rt) 0:4 else waiver(), expand = expansion(mult = c(0, 0.05))) +
    labs(title = panels[[p]], x = NULL,
         y = if (is_rt) "Reproduction number" else if (p == "general") "Per 100,000 people" else
           "Per 100,000 people per day") +
    coord_cartesian(clip = "off") + my_theme
  if (top) {
    g <- g + annotate("text", x = events$date, y = Inf, label = events$label, angle = 90,
                      hjust = -0.08, vjust = 0.5, size = 2.3, colour = "grey25") +
      theme(plot.title = element_text(margin = margin(b = 44)))
  }
  if (!bottom) g <- g + theme(axis.text.x = element_blank())
  g
}
fig <- plot_panel("symptomatic", top = TRUE) + plot_panel("admissions", top = TRUE) +
  plot_panel("deaths") + plot_panel("general") +
  plot_panel("rt", bottom = TRUE) + plot_panel("rt_eff", bottom = TRUE) +
  plot_layout(ncol = 2, guides = "collect") & theme(legend.position = "bottom")
ggsave("Epidemics_Over_Time.pdf", fig, width = 7, height = 7.4)
ggsave("Epidemics_Over_Time.png", fig, width = 7, height = 7.4, dpi = 300)
