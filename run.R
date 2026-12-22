library(orderly1)

# A data task to take the raw ONS population estimates, clean it, and output as an .rds formatted for downstream purposes
ONS_data_task <- orderly_run("00_population_projections")
orderly_commit(ONS_data_task)

# This task simulates the role of what was once a live data pulling task. Now it links pre-saved model parameters to a trackable dependancy
parsed_data_task <- orderly_run("01_parsed_data")
orderly_commit(parsed_data_task)

################################################
# Scenarios
# Every scenario and its arguments are listed in scenarios.csv (one row per
# scenario ID; see docs/revision_plan.md). Only rows with ready = TRUE can run.
# The arguments are:
#   population_assumptions: "rtm_baseline" (historic 2020 population, labelled 2019),
#                           "ONS_NHS_region_principal", "ONS_NHS_region_low_migration",
#                           "ONS_NHS_region_high_migration" (ONS regional projections),
#                           "ONS_NHS_region_size_only" (2020 age structure scaled to the
#                           principal projection's regional totals),
#                           "ONS_NHS_region_age_only" (the principal projection's age
#                           structure scaled to the 2020 regional totals)
#   population_year:        2019 for rtm_baseline; otherwise 2027, 2037 or 2047
#   vaccine_supply:         "observed" (historic daily doses), "scaled_total" (x total
#                           population growth), "scaled_by_age" (x age-specific growth),
#                           "scaled_by_age_even" (as many doses as scaled_by_age, observed
#                           timing), "scaled_total_plus30" (scaled_total x 1.3; about 23%
#                           more doses given than in 2020-22, the rest unused), "none"
#                           (no vaccination)
#   vaccine_allocation:     "observed" (historic age pattern), "jcvi" (JCVI queue, oldest
#                           first), "younger_first" (under-50s, ages 15-49, ahead of
#                           50-69s; ages 5-14 vaccinated as under oldest first)
#   contact_assumptions:    "polymod" (default); sensitivities in R/contacts.R
#   severity_assumptions:   "covid_fit" (default); sensitivities in R/severity_profiles.R
# The submitted scenarios map to: historic vaccinations = observed x observed;
# scaled by age = scaled_by_age x observed; scaled and reallocated = scaled_total x jcvi.
#
# On the HPC each task runs in its own R process via the BMRC_*.R wrappers, which
# read the same file. The loops below are for small local runs: 03_simulations
# clears sircovid's transmission-matrix cache at the end of each run.
scenarios <- read.csv("scenarios.csv", stringsAsFactors = FALSE)
scenarios <- scenarios[scenarios$ready, ]
pars_02 <- c("assumptions", "deterministic", "population_assumptions",
             "population_year", "vaccine_supply", "vaccine_allocation",
             "contact_assumptions", "severity_assumptions")
configs <- unique(scenarios[, pars_02])  # one 02/04/05/06 run per distinct configuration

################################################
# Parameters Task
# A task that sets the "rules" that the model simulation will follow, such as what assumptions to use.
for(task_id in 1:nrow(configs)){
  orderly_run("02_parameters",
              parameters = as.list(configs[task_id, ]),
              use_draft = "newer")
}

################################################
# Simulations task
# This will take a while, as we run the model n_iterations times to sample
# Production runs use 2,000 iterations (1,000 posterior draws x 2) on the HPC
n_iterations <- 20

regions <- sircovid::regions("england")
# Create all combinations of scenario and region
param_grid <- merge(scenarios[, c("scenario_id", pars_02)],
                    data.frame(region = regions, stringsAsFactors = FALSE))

for(task_id in 1:nrow(param_grid)){
  orderly_run("03_simulations",
              parameters = c(as.list(param_grid[task_id, ]),
                             param_iterations = n_iterations),
              use_draft = "newer")
}

################################################
# Combine regional simulations into one dataframe
# Calculate the mean and 95%CrI for all output measures
for(task_id in 1:nrow(configs)){
  orderly_run("04_combine_simulations",
              parameters = c(as.list(configs[task_id, ]),
                             param_iterations = n_iterations),
              use_draft = "newer")
  ## The parsed_simulations task is a convenience, it ports over just the processed
  ## data from combined_simulations to avoid having to transfer all the large
  ## original simulation objects from the HPC.
  orderly_run("06_parsed_simulations",
              parameters = c(as.list(configs[task_id, ]),
                             param_iterations = n_iterations),
              use_draft = "newer")
}

##################################################
# Extract and combine the vaccine information from simulations task
for(task_id in 1:nrow(configs)){
  orderly_run("05_combine_vaccinations",
              parameters = c(as.list(configs[task_id, ]),
                             param_iterations = n_iterations),
              use_draft = "newer")
}

##################################################
# Paired contrasts between scenarios
# Compares every ready scenario with its reference(s) in scenarios.csv, draw by
# draw. Run analysis/prepare_07_contrasts.R first whenever scenarios.csv changes:
# it writes the orderly.yml and registry copy of 07 to 10.
orderly_run("07_contrasts",
            parameters = list(param_iterations = n_iterations),
            use_draft = "newer")
# B5: how much of each excess a static age-standardised calculation predicts
orderly_run("08_static_benchmark",
            parameters = list(param_iterations = n_iterations),
            use_draft = "newer")
# Hospital occupancy on the dates of the historical interventions
orderly_run("09_occupancy_at_interventions",
            parameters = list(param_iterations = n_iterations),
            use_draft = "newer")
# B2: boosters scheduled before people are eligible (reads 02, not 06)
orderly_run("10_booster_feasibility", use_draft = "newer")

##################################################
# Plotting
##################################################
# The figures compare the central scenario ("scaled and reallocated") with the
# historic baseline (observed x observed in the 2020 population).

orderly_run("Fig1_Population_Change",
            parameters = list(population_assumptions = "ONS_NHS_region_principal",
                              vaccine_supply = "scaled_total",
                              vaccine_allocation = "jcvi",
                              param_iterations = n_iterations,
                              population_year = 2047),
            use_draft = "newer")

orderly_run("Fig2_Transmission_matrices",
            use_draft = "newer")

orderly_run("Fig3_Vaccine_Illustrative",
            parameters = list(population_assumptions = "ONS_NHS_region_principal",
                              param_iterations = n_iterations),
            use_draft = "newer")

orderly_run("Fig4_Health_Outcomes",
            parameters = list(vaccine_supply = "scaled_total",
                              vaccine_allocation = "jcvi",
                              param_iterations = n_iterations),
            use_draft = "newer")

orderly_run("Fig5_Transmission_Differences",
            parameters = list(vaccine_supply = "scaled_total",
                              vaccine_allocation = "jcvi",
                              population_year = 2047,
                              param_iterations = n_iterations),
            use_draft = "newer")

orderly_run("Fig6_Facetting",
            parameters = list(param_iterations = n_iterations),
            use_draft = "newer")
