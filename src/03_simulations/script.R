
set.seed(42L)
source("global_util.R")
## sircovid caches transmission matrices by region name only, ignoring the
## population. Clear it before anything is built, so that a matrix left by an
## earlier task in this R session (e.g. 02_parameters) is not reused.
sircovid:::clear_cache()
# 1) load the baseline (from severity_parameters)
baseline_list <- readRDS("parameters/base.rds")
if (!region %in% names(baseline_list)) stop("Region not found in parameters_base.rds; names: ", paste(names(baseline_list), collapse = ", "))
baseline <- baseline_list[[region]]

epoch_dates <- baseline$epoch_dates
final_date <- baseline$date
## Remove all epoch dates that are beyond our final date
epoch_dates <- epoch_dates[epoch_dates <= sircovid_date(final_date)]
# 2) source the transform helpers (this will define compute_severity(), compute_progression(), compute_observation(), make_transform())
#source("parameters/transform.R")

#############################################################
# Create a private environment and inject the required globals
transform_env <- new.env(parent = baseenv())
transform_env$assumptions <- assumptions

# source the transform into that environment so functions defined there close over it
sys.source("parameters/transform.R", envir = transform_env)

# Grab the make_transform function from the sourced environment
if (!exists("make_transform", envir = transform_env, inherits = FALSE)) {
  stop("make_transform not found in parameters/transform.R when sourced in transform_env")
}
make_transform_fn <- get("make_transform", envir = transform_env, inherits = FALSE)

# Now create the transform closure with baseline (the closure will capture transform_env,
# so it will find 'assumptions' and other globals there at runtime)
transform_fun <- make_transform_fn(baseline)
#########################################################################################

# 3) load the pars samples from the 1000 fits of the severity paper:
severity_fits_parameters <- readRDS("data/severity_fits_parameters.rds")
severity_fits_parameters <- severity_fits_parameters[[region]]

final_hosps <- list()
final_vaccs <- list()
final_coverage <- list()

## Population for coverage denominators (rtm_baseline has no stored population)
if(population_assumptions == "rtm_baseline"){
  coverage_population <- sircovid:::sircovid_population(region)
}else{
  coverage_population <- baseline$population
}
coverage_age_groups <- c("0-4", "5-9", "10-14", "15-19", "20-24", "25-29",
                         "30-34", "35-39", "40-44", "45-49", "50-54", "55-59",
                         "60-64", "65-69", "70-74", "75-79", "80+")

## Explicit seeds (revision plan, codebase change 3). Without one, dust seeds
## from R's random number generator, so scenarios share random numbers only
## while nothing else draws from it. The seed is a fixed function of region,
## iteration and epoch, so every scenario run for the same region and
## iteration gets the same random numbers in each epoch.
simulation_seed <- function(region, iteration, epoch) {
  region_index <- match(region, sircovid::regions("england"))
  stopifnot(!is.na(region_index), iteration < 1e5, epoch < 10)
  as.integer(region_index * 1e6 + iteration * 10 + epoch)
}

## Per-draw summaries (revision plan, codebase change 5). Cumulative counts
## by age are read from the model's age-specific states at the end of each
## period; the total is the last saved day. Periods: to 31 May 2021; Delta
## 1 Jun-30 Nov 2021; Omicron 1 Dec 2021 to the final date.
## admissions = confirmed admissions + in-hospital diagnoses (the paper's
## definition, = total_hospitalisations); hospital_entries also counts patients
## never confirmed.
summary_age_states <- c(infections = "cum_infections_disag",
                        admissions = "diagnoses_admitted",
                        hospital_entries = "cum_admit_by_age",
                        hospital_deaths = "D_hosp",
                        community_deaths = "D_non_hosp")
period_ends <- c(pre_delta = sircovid_date("2021-05-31"),
                 delta = sircovid_date("2021-11-30"))
final_summary <- list()

## Posterior row for each iteration. The 1,000 draws are stored in chain
## order (neighbouring rows are nearly identical), so runs with fewer
## iterations than rows take evenly spaced rows (20 iterations: rows 1, 51,
## ..., 951) rather than rows 1..n. Runs with at least as many iterations as
## rows (production: 2,000) cycle through every row: iteration i uses row
## ((i - 1) mod 1000) + 1, as before.
n_rows <- nrow(severity_fits_parameters)
posterior_rows <- if (param_iterations >= n_rows) {
  ((seq_len(param_iterations) - 1) %% n_rows) + 1
} else {
  floor((seq_len(param_iterations) - 1) * n_rows / param_iterations) + 1
}

## Begin the simulation process
for(i in 1:param_iterations){
  idx <- posterior_rows[i]
  numeric_initial <- severity_fits_parameters[idx,]
  if (is.null(names(numeric_initial))) stop("initial vector is not named — something unexpected in pars_meta$mcmc$initial()")
  
  # call the transform to get the multistage parameters object
  multistage_params <- transform_fun(numeric_initial)
  iteration_hosps <- NULL
  iteration_vaccs <- NULL
  boundary_values <- list()
  # Each epoch is run separately, as they initialise differently
  for(j in 1:(length(epoch_dates)+1)){
    mod <- sircovid::lancelot$new(multistage_params[[j]]$pars, ifelse(j==1, 0, (epoch_dates[j-1]/multistage_params[[j-1]]$pars$dt)-1),
                                  1, seed = simulation_seed(region, i, j)) #pars, init time, n_particles, seed
    if(j == length(epoch_dates)+1){
      end <- sircovid_date(final_date) / multistage_params[[j]]$pars$dt - 1
    }else{
      end <- epoch_dates[j] / multistage_params[[j]]$pars$dt - 1
    }
    
    info <- mod$info()
    
    if(j == 1){
      initial <- sircovid::lancelot_initial(info, 1, multistage_params[[j]]$pars)
    } else{
      initial <- where_we_left_off
      initial <- multistage_params[[j]]$transform_state(matrix(initial, ncol = 1), old_info, info)
    }
    
    mod$update_state(state = initial)
    
    ## Return "interesting" state indices:
    ## https://mrc-ide.github.io/sircovid/reference/lancelot_index.html
    
    ## Note, only save vaccinations for the first 100 iterations, it's really overkill after that.
    if(i > 100){
      index <- c(sircovid::lancelot_index(info)$run,
                 deaths_comm = info$index[["D_comm_tot"]],
                 deaths_hosp = info$index[["D_hosp_tot"]],
                 admitted = info$index[["cum_admit_conf"]],
                 diagnoses = info$index[["cum_new_conf"]],
                 sympt_cases = info$index[["cum_sympt_cases"]],
                 sympt_cases_over25 = info$index[["cum_sympt_cases_over25"]],
                 D_tot = info$index[["D_tot"]],
                 D_inc = info$index[["D_inc"]],
                 ihr = info$index[["ihr"]],
                 hfr = info$index[["hfr"]],
                 ifr = info$index[["ifr"]],
                 #cum_n_vaccinated = info$index[["cum_n_vaccinated"]], #Currently the dimension causes rbind issues, maybe return to this later
                 S = info$index[["S"]], #Needed for Rt calculations
                 prob_strain = info$index[["prob_strain"]], #Needed for Rt calculations
                 R = info$index[["R"]], #Needed for Rt calculations
                 # Extract prop_protected
                 protected_S_vaccinated = info$index[["protected_S_vaccinated"]],
                 protected_R_vaccinated = info$index[["protected_R_vaccinated"]],
                 protected_R_unvaccinated = info$index[["protected_R_unvaccinated"]]
                 )
    }else{
      index <- c(sircovid::lancelot_index(info)$run,
                 deaths_comm = info$index[["D_comm_tot"]],
                 deaths_hosp = info$index[["D_hosp_tot"]],
                 admitted = info$index[["cum_admit_conf"]],
                 diagnoses = info$index[["cum_new_conf"]],
                 sympt_cases = info$index[["cum_sympt_cases"]],
                 sympt_cases_over25 = info$index[["cum_sympt_cases_over25"]],
                 D_tot = info$index[["D_tot"]],
                 D_inc = info$index[["D_inc"]],
                 ihr = info$index[["ihr"]],
                 hfr = info$index[["hfr"]],
                 ifr = info$index[["ifr"]],
                 #cum_n_vaccinated = info$index[["cum_n_vaccinated"]], #Currently the dimension causes rbind issues, maybe return to this later
                 S = info$index[["S"]], #Needed for Rt calculations
                 prob_strain = info$index[["prob_strain"]], #Needed for Rt calculations
                 R = info$index[["R"]], #Needed for Rt calculations
                 # Extract prop_protected
                 protected_S_vaccinated = info$index[["protected_S_vaccinated"]],
                 protected_R_vaccinated = info$index[["protected_R_vaccinated"]],
                 protected_R_unvaccinated = info$index[["protected_R_unvaccinated"]],
                 #The additional vaccinated
                 cum_vaccinated = info$index[["cum_n_vaccinated"]])
    }
    
    ## Age-specific cumulative states for the per-draw summaries (removed
    ## again straight after the simulation, below)
    age_index <- unlist(lapply(summary_age_states, function(s) info$index[[s]]),
                        use.names = FALSE)
    names(age_index) <- unlist(lapply(summary_age_states, function(s)
      paste0("agecum_", s, "_", seq_along(info$index[[s]]))))
    index <- c(index, age_index)
    
    
    ## Set the "index" vector that is used to return a subset of pars after using run(). 
    ## If this is not used then run() returns all elements in the state vector, which may be excessive and slower than necessary
    mod$set_index(index)
    
    ## Simulate model:
    time_series <- seq(from = ifelse(j==1, 0, (epoch_dates[j-1]/multistage_params[[j]]$pars$dt)),
                       to= end,
                       by = 4)
    res_sim <- mod$simulate(time_series)[,1,]
    
    ## Per-draw summaries: keep the age-specific cumulative states at the
    ## period ends that fall in this epoch (and at the last saved day of the
    ## final epoch), then drop their rows. Their size changes between epochs
    ## (age group x vaccine class), so they are not kept as trajectories.
    is_age_state <- startsWith(names(index), "agecum_")
    time_epoch <- res_sim[which(names(index) == "time"), ]
    for (b in names(period_ends)) {
      k <- which(time_epoch == period_ends[[b]])
      if (length(k) == 1) boundary_values[[b]] <- res_sim[is_age_state, k]
    }
    if (j == length(epoch_dates) + 1) {
      boundary_values[["end"]] <- res_sim[is_age_state, ncol(res_sim)]
    }
    res_sim <- res_sim[!is_age_state, ]
    index <- index[!is_age_state]
    
    # Expand to the full state space again to extract our initialisation point for the next epoch
    mod$set_index(seq(1,length(initial)))
    # And extract the end point:
    where_we_left_off <- mod$run(end)[,1]
    
    ## Calculate Rt
    if(multistage_params[[j]]$pars$n_strains == 1){
      Rt <- sircovid::lancelot_Rt(time = time_series,
                                  S = matrix(res_sim[grep("^S[0-9]+$", names(index)),], nrow = 19),
                                  p = multistage_params[[j]]$pars,
                                  R = NULL, #NULL IF ONE STRAIN
                                  prob_strain = NULL, #NULL IF ONE STRAIN
                                  type = NULL,
                                  weight_Rt = TRUE,
                                  keep_strains_Rt = TRUE)
    } else{
      n_strains <- multistage_params[[j]]$pars$n_strains
      n_Rs <- multistage_params[[j]]$pars$n_strains_R
      n_vaccs <- multistage_params[[j]]$pars$n_vacc_classes
      n_groups <- multistage_params[[j]]$pars$n_groups
      
      Rt <- sircovid::lancelot_Rt(time = time_series,
                                  S = matrix(res_sim[grep("^S[0-9]+$", names(index)),], nrow = n_groups*n_vaccs),
                                  p = multistage_params[[j]]$pars,
                                  R = matrix(res_sim[grep("^R[0-9]+$", names(index)),], nrow = n_groups*n_Rs*n_vaccs), 
                                  prob_strain = matrix(res_sim[grep("prob_strain", names(index)),], nrow = 2), 
                                  type = NULL,
                                  weight_Rt = TRUE,
                                  keep_strains_Rt = FALSE)
    }
    ## Update index to include the Rt calculations
    index["eff_Rt_all"] <- 0L
    index["eff_Rt_general"] <- 0L
    index["Rt_all"] <- 0L
    index["Rt_general"] <- 0L
    ## And add the trajectories to res_sim
    res_sim <- rbind(res_sim, 
                     eff_Rt_all = Rt$eff_Rt_all, 
                     eff_Rt_general = Rt$eff_Rt_general, 
                     Rt_all = Rt$Rt_all, 
                     Rt_general = Rt$Rt_general)
    
    ## -compute prevalence-weighted total protection, while
    ## prob_strain is still available -- same formula as spimalot's
    ## calc_weighted_protected(): sum(protected_strain * prob_strain)
    protected_names <- c("protected_S_vaccinated", "protected_R_vaccinated",
                         "protected_R_unvaccinated")
    
    if (multistage_params[[j]]$pars$n_strains == 1) {
      # only one strain circulating this epoch -- it already IS the
      # total, since weight on strain 1 is trivially 1
      weighted <- res_sim[protected_names, , drop = FALSE]
    } else {
      prob_strain_rows <- res_sim[c("prob_strain1", "prob_strain2"), , drop = FALSE]
      weighted <- do.call(rbind, lapply(protected_names, function(nm) {
        strain_rows <- res_sim[paste0(nm, c("1", "2")), , drop = FALSE]
        colSums(strain_rows * prob_strain_rows)
      }))
    }
    rownames(weighted) <- paste0(protected_names, "_weighted")
    
    index[paste0(protected_names, "_weighted")] <- 0L
    res_sim <- rbind(res_sim, weighted)
    ## ---- end protection weighting
    
    ## To save space, we'll now cut the S, prob_strain, and R vectors. From res_sim AND index
    res_sim <- res_sim[-c(grep("^S[0-9]+$", names(index)), grep("prob_strain", names(index)), grep("^R[0-9]+$", names(index))),]
    ## And cut them from the index vector too.
    index <- index[-c(grep("^S[0-9]+$", names(index)), grep("prob_strain", names(index)), grep("^R[0-9]+$", names(index)))]
    
    ## Also, because vaccine dimensions keep changing, it'll likely be safer to just save them in a separate item.
    if(i < 101){
      res_vacc <- res_sim[grep("^cum_vaccinated[0-9]+$", names(index)),]
      if(!is.null(iteration_vaccs)){
        vacc_dim <- max(nrow(iteration_vaccs), nrow(res_vacc))
        if(nrow(iteration_vaccs) < vacc_dim){
          missing_rows <- vacc_dim - nrow(iteration_vaccs)
          iteration_vaccs <- rbind(iteration_vaccs, matrix(0, nrow = missing_rows, ncol = ncol(iteration_vaccs)))
        }
      }
      iteration_vaccs <- cbind(iteration_vaccs, res_vacc)
      ## Now remove cum_n_vaccinated from res_sim and index:
      res_sim <- res_sim[-grep("^cum_vaccinated[0-9]+$", names(index)),]
      index <- index[-grep("^cum_vaccinated[0-9]+$", names(index))]
      
    }

    ## if j = 1, then protected_* categories are only dim 1, but for all other j it will be 2, so we need to inflate in the extra rows
    if(j == 1){
      targets <- c(
        "protected_S_vaccinated",
        "protected_R_vaccinated",
        "protected_R_unvaccinated"
      )
      
      for (target in rev(targets)) {  # reverse order so row indices don't shift
        target_index <- which(rownames(res_sim) == target)
        
        # Rename original row
        rownames(res_sim)[target_index] <- paste0(target, "1")
        
        # Create new zero row
        new_row <- matrix(0, nrow = 1, ncol = ncol(res_sim))
        colnames(new_row) <- colnames(res_sim)
        rownames(new_row) <- paste0(target, "2")
        
        # Insert immediately below original row
        res_sim <- rbind(
          res_sim[1:target_index, , drop = FALSE],
          new_row,
          res_sim[(target_index + 1):nrow(res_sim), , drop = FALSE]
        )
      }
    }
    
    iteration_hosps <- cbind(iteration_hosps, res_sim)
    old_info <- info
  }
  
  ## Final dose-1, dose-2 and booster coverage by age, read from the end state
  ## (no random draws). cum_n_vaccinated[i, j] counts vaccinations out of
  ## vaccine class j (vaccinations and rate-based moves such as waning), so
  ## class 1 = dose 1 and class 3 = dose 2. Class 5 (dose 2 waned) has no
  ## rate-based moves out, and sircovid books boosters that skip from class 4
  ## as passing through class 5, so class 5 = all boosters (the count its
  ## own missed-dose accounting uses). Doses are counted when they take
  ## effect (7 days after dose 2 or a booster is given).
  n_vacc_classes <- multistage_params[[length(epoch_dates) + 1]]$pars$n_vacc_classes
  cum_vaccinated <- matrix(where_we_left_off[info$index[["cum_n_vaccinated"]]],
                           ncol = n_vacc_classes)
  final_coverage[[i]] <- data.frame(iteration = i,
                                    posterior_row = idx,
                                    age_group = coverage_age_groups,
                                    population = coverage_population,
                                    dose1 = cum_vaccinated[1:17, 1],
                                    dose2 = cum_vaccinated[1:17, 3],
                                    dose3 = cum_vaccinated[1:17, 5])
  
  ## Per-draw summaries: cumulative counts by age and period, and peak
  ## occupancy by period (regional; England peaks are taken in 04 from the
  ## summed trajectories)
  stopifnot(all(c(names(period_ends), "end") %in% names(boundary_values)))
  cumulative_by_age <- function(values, state) {
    x <- values[startsWith(names(values), paste0("agecum_", state, "_"))]
    rowSums(matrix(x, nrow = 19))[1:17] # sum over vaccine classes; CHW, CHR empty
  }
  cumulative <- lapply(boundary_values[c(names(period_ends), "end")], function(v)
    vapply(summary_age_states, function(s) cumulative_by_age(v, s), numeric(17)))
  by_period <- list(pre_delta = cumulative$pre_delta,
                    delta = cumulative$delta - cumulative$pre_delta,
                    omicron = cumulative$end - cumulative$delta,
                    total = cumulative$end)
  time_all <- iteration_hosps["time", ]
  in_period <- list(pre_delta = time_all <= period_ends[["pre_delta"]],
                    delta = time_all > period_ends[["pre_delta"]] &
                      time_all <= period_ends[["delta"]],
                    omicron = time_all > period_ends[["delta"]],
                    total = rep(TRUE, length(time_all)))
  final_summary[[i]] <- bind_rows(lapply(names(by_period), function(p) {
    m <- by_period[[p]]
    m <- cbind(m, all_deaths = m[, "hospital_deaths"] + m[, "community_deaths"])
    counts <- data.frame(period = p,
                         age_group = rep(c(coverage_age_groups, "all"), ncol(m)),
                         outcome = rep(colnames(m), each = 18),
                         value = c(rbind(m, colSums(m))),
                         day = NA_real_)
    peaks <- bind_rows(lapply(c(peak_general = "general", peak_icu = "icu"), function(s) {
      y <- iteration_hosps[s, in_period[[p]]]
      data.frame(value = max(y), day = time_all[in_period[[p]]][which.max(y)])
    }), .id = "outcome")
    bind_rows(counts, mutate(peaks, period = p, age_group = "all"))
  })) %>%
    mutate(iteration = i, posterior_row = idx)
  
  #Make a total hospitalisations over all ages variable:
  iteration_hosps <- rbind(
    iteration_hosps,
    total_hospitalisations = iteration_hosps["admitted_inc", ] + iteration_hosps["diagnoses_inc", ]
  )
  final_hosps[[i]] <- iteration_hosps
  
  if(i < 101){
    final_vaccs[[i]] <- iteration_vaccs
  }

}
dir.create("outputs")
saveRDS(final_hosps, "outputs/model_simulations.rds")
saveRDS(final_vaccs, "outputs/vaccine_simulations.rds")

## Per-draw summaries (tidy, one row per iteration x period x age group x
## outcome; day is the sircovid day of a peak, NA for counts). Every outcome
## is from the model states, before any reporting delay.
bind_rows(final_summary) %>%
  mutate(scenario_id = scenario_id, region = region,
         date = as.Date("2019-12-31") + day) %>% # sircovid day 1 = 2020-01-01
  select(scenario_id, region, iteration, posterior_row, period, age_group,
         outcome, value, date) %>%
  saveRDS("outputs/per_draw_summary.rds")

## Per-draw final vaccine coverage by age and dose (tidy, one row per
## iteration x age group x dose)
bind_rows(final_coverage) %>%
  pivot_longer(c(dose1, dose2, dose3), names_to = "dose", names_prefix = "dose",
               values_to = "n_vaccinated") %>%
  mutate(scenario_id = scenario_id,
         region = region,
         dose = as.integer(dose),
         coverage = n_vaccinated / population) %>%
  select(scenario_id, region, iteration, posterior_row, age_group, dose,
         population, n_vaccinated, coverage) %>%
  write.csv("outputs/per_draw_coverage.csv", row.names = FALSE)
index["total_hospitalisations"] <- 0L
saveRDS(index, "outputs/index.rds")

england_data <- read_csv("data/england_region_data.csv")
this_region <- region
england_data %>%
  filter(region == this_region) %>%
  select(c("date", "ons_death_hospital"))-> england_data
england_data$date <- sircovid::sircovid_date(england_data$date)             

# extract row r from each matrix and keep as list of vectors

lst_row <- map(final_hosps, function(m) m[which(names(index) == "deaths_hosp_inc"), ])
# convert to tibble with time as column
df <- tibble::enframe(lst_row, name = "draw") %>%   # draw = 1..100, value = numeric vector
  tidyr::unnest_longer(value) %>%               # expand each vector to rows
  group_by(pos = rep(seq_along(lst_row[[1]]), times = length(lst_row))) %>% 
  # alternative: use index while unnesting; above ensures a 'pos' column (1..L)
  summarise(
    time = first(pos) - 1,
    mean = mean(value, na.rm = TRUE),
    lower = quantile(value, 0.025, na.rm = TRUE),
    upper = quantile(value, 0.975, na.rm = TRUE),
    .groups = "drop"
  ) %>%
  select(time, mean, lower, upper)

# ggplot(df, aes(x = time, y = mean)) +
#   geom_line() +
#   geom_ribbon(aes(ymin = lower, ymax = upper), alpha = 0.2) +
#   geom_point(data = england_data, aes(x = date, y = ons_death_hospital )) +
#   theme_minimal()
if(population_assumptions == "rtm_baseline"){
  total_pop <- sum(sircovid:::sircovid_population(region))
}else{
  total_pop <- sum(baseline$population)
}

ggplot() +
  # Simulation ribbon
  geom_ribbon(
    data = df,
    aes(x = as.Date(sircovid::sircovid_date_as_date(time)), 
        ymin = lower/total_pop*1000, 
        ymax = upper/total_pop*1000, 
        fill = "95% CrI"),
    alpha = 0.18,
    colour = NA
  ) +
  # Simulation mean
  geom_line(
    data = df,
    aes(x = as.Date(sircovid::sircovid_date_as_date(time)), y = mean/total_pop*1000, 
        colour = "Model mean"),
    size = 1.1
  ) +
  # Observed data
  geom_point(
    data = england_data,
    aes(x = as.Date(sircovid::sircovid_date_as_date(date)), y = ons_death_hospital/sum(sircovid:::sircovid_population(region))*1000, colour = "Observed"),
    size = 2.2,
    alpha = 0.65
  ) +
  
  # Colour/fill scales
  scale_colour_manual(
    name = "",
    values = c(
      "Model mean" = "#1B73BA",
      "Observed"   = "#B60000"
    )
  ) +
  scale_fill_manual(
    name = "",
    values = c("95% CrI" = "#1B73BA")
  ) +
  
  # Theme
  theme_minimal(base_size = 14) +
  theme(
    panel.grid.major = element_line(colour = "grey85"),
    panel.grid.minor = element_blank(),
    legend.position = "top",
    legend.text = element_text(size = 13),
    axis.title = element_text(size = 14, face = "bold"),
    axis.text = element_text(size = 12),
    plot.title = element_text(size = 16, face = "bold"),
    plot.subtitle = element_text(size = 13),
    plot.caption = element_text(size = 11, colour = "grey40")
  ) +
  
  labs(
    title = "Modelled COVID-19 Hospital Deaths vs Observed Data",
    subtitle = sprintf("Mean model trajectory with 95%% credible interval - %s", this_region),

    x = "Time (days)",
    y = "Daily hospital deaths (per 1000 people)"
  ) -> p1

ggsave(
  filename = "outputs/model_vs_observed.png",
  plot = p1,
  width = 10,      # inches
  height = 6,      # inches
  dpi = 320        # high resolution
)

#Save the contact matrix
c_mat <- multistage_params[[1]]$pars$m
saveRDS(c_mat, "contact_matrix.rds")
#Save the parameters for easier cross-reference
param_text <- sprintf("Parameters: \n
                      scenario_id: %s \n
                      population_assumptions: %s \n
                      population_year: %s \n
                      region: %s \n
                      vaccine_supply: %s \n
                      vaccine_allocation: %s \n
                      contact_assumptions: %s \n
                      severity_assumptions: %s \n
                      param_iterations: %s",
                      scenario_id, population_assumptions, population_year, region, vaccine_supply, vaccine_allocation, contact_assumptions, severity_assumptions, param_iterations)
writeLines(param_text, "parameters.txt")

## Clear cache so we don't re-use transmission matrices in future counterfactuals
sircovid:::clear_cache()



