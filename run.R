## run.R: the whole analysis, from ONS projections to the figures.
##
## A small local version, to follow what happens at each step. Run it from the repo
## root, line by line. The results in the paper use 2,000 iterations, and those
## simulations are normally run on the cluster (docs/BMRC_guide.md).
##
## Each step is an orderly task in src/<task>. Its output is saved in
## draft/<task>/<id>, and later tasks find the newest run with matching settings.
##
##   00_population_projections      ONS population projections
##   01_parsed_data                 fitted posterior (1,000 draws) and epidemic data
##        |
##   02_parameters                  one scenario: population, vaccines, contacts, severity
##        |
##   03_simulations                 one scenario in one region
##        |
##   04_combine_simulations         the 7 regions and England together
##   05_combine_vaccinations        the same, for vaccination
##   06_parsed_simulations          04 without the large simulation files
##        |
##   07_contrasts                   paired comparisons between scenarios
##   08_static_benchmark            what age standardisation alone predicts
##   09_occupancy_at_interventions  hospital beds on the dates policy changed
##   10_booster_feasibility         checks on the booster schedules (reads 02, not 06)
##        |
##   Fig01 to Fig05, 0S8            the figures and SI tables
##
## Where to read more:
##   scenarios.csv            every scenario, its arguments and what it is compared with
##   docs/revision_plan.md    what each scenario is for
##   docs/decisions.md        why things are done this way (D-001, D-002, ...)
##   docs/progress_log.md     what was run, when, and the run IDs

library(orderly1)

# Number of simulations per scenario and region, used in every step below.
# The paper uses 2,000: 1,000 posterior draws x 2 stochastic runs.
n_iterations <- 100

################################################
# Step 1. Population projections
################################################
# Reads the ONS spreadsheets and writes the population by age and NHS region, for the
# principal projection and its variants. orderly_commit() moves a run from draft/ to
# archive/.
ONS_data_task <- orderly_run("00_population_projections")
orderly_commit(ONS_data_task)

################################################
# Step 2. Fitted parameters and data
################################################
# Stands in for what was once a live data task. It holds the posterior of the model
# fitted in Perez-Guzman et al. (2023), and the vaccination and epidemic data. Nothing
# in this repo re-fits the model.
parsed_data_task <- orderly_run("01_parsed_data")
orderly_commit(parsed_data_task)

################################################
# Step 3. The scenarios
################################################
# scenarios.csv has one row per scenario. To add one, add a row; the comparison
# tasks read the same file. Only rows with ready = TRUE are used.
#
# The modules:
#   A  the historic 2020 baseline (A1), the main 2047 scenario (A2_central), other
#      years, and low and high migration
#   B  2020 population vaccinated oldest first (B1), no vaccination, and the scenarios
#      that separate population size, age structure and vaccines
#   C  how many vaccine doses there are, and who gets them first
#   D  contact patterns from the 2024-25 Reconnect survey
#   E  severity within the 80+ group, and influenza-like pathogens
#   G  older and younger age structures in 2047
#
# Each scenario is compared with two others, given in scenarios.csv:
#   same_rule_reference_id  the 2020 population under the same vaccine rule. This is the
#                           headline comparison (D-004): A2_central against B1
#   reference_id            a second comparison, often with what really happened (A1)
#
# The arguments:
#   population_assumptions
#     rtm_baseline                    the 2020 population. Its population_year is 2019
#                                     in the code, but the data are ONS mid-2020
#     ONS_NHS_region_principal        principal projection
#     ONS_NHS_region_low_migration    low and high migration projections
#     ONS_NHS_region_high_migration
#     ONS_NHS_region_old_age          older and younger age structure variants
#     ONS_NHS_region_young_age
#     ONS_NHS_region_size_only        2020 age structure, 2047 regional totals
#     ONS_NHS_region_age_only         2047 age structure, 2020 regional totals
#   population_year
#     2019 with rtm_baseline; otherwise 2027, 2037 or 2047
#   vaccine_supply: how many doses there are each day
#     observed             the doses given in 2020-22
#     scaled_total         grown with the total population (+14% in 2047)
#     scaled_by_age        grown with each age group (+20%, more of it early on)
#     scaled_by_age_even   as many doses as scaled_by_age, with the 2020-22 timing
#     scaled_total_plus30  scaled_total x 1.3. Only about 23% more doses than in 2020-22
#                          are given, because everyone willing is reached
#     none                 no vaccination
#   vaccine_allocation: who gets them
#     observed             the age pattern of the real rollout
#     jcvi                 JCVI priority order, oldest first
#     younger_first        ages 15-49 ahead of 50-69s; ages 5-14 as under jcvi
#   contact_assumptions (src/02_parameters/R/contacts.R)
#     polymod                  the survey the model was fitted with (default)
#     reconnect                2024-25 survey, all contacts
#     reconnect_individual     2024-25 survey, individually reported contacts only
#     flu_susceptibility       children more susceptible
#     flu_2009_susceptibility  children more, adults aged 50 and over less susceptible
#   severity_assumptions (src/02_parameters/R/severity_profiles.R)
#     covid_fit            as fitted (default)
#     reweight_80plus      80+ severity raised for the older mix within that group
#     flu_ushape_deflated  influenza-like admission risk by age
#     flu_ushape           the same, not adjusted for influenza attack rates (SI only)
scenarios <- read.csv("scenarios.csv", stringsAsFactors = FALSE)
scenarios <- scenarios[scenarios$ready, ]
# To try only a few, for example the main 2047 scenario and its 2020 reference:
# scenarios <- scenarios[scenarios$scenario_id %in% c("A2_central", "B1"), ]
# That is enough for steps 4 to 6; the figures in step 8 need every scenario.

pars_02 <- c("assumptions", "deterministic", "population_assumptions",
             "population_year", "vaccine_supply", "vaccine_allocation",
             "contact_assumptions", "severity_assumptions")
configs <- unique(scenarios[, pars_02])

################################################
# Step 4. Parameters
################################################
# Builds everything that defines a scenario, for all regions: population, vaccine
# schedule, contact matrix and severity.
for (i in seq_len(nrow(configs))) {
  # sircovid remembers contact matrices by region name and ignores the population, so
  # its cache is cleared between scenarios (03 does this itself)
  sircovid:::clear_cache()
  orderly_run("02_parameters",
              parameters = as.list(configs[i, ]),
              use_draft = "newer")
}

################################################
# Step 5. Simulations
################################################
# Runs the model once per scenario and region. Seeds are fixed by region, iteration and
# epoch, so iteration i of two scenarios can be compared directly.
# Normally run on the cluster with 2,000 iterations (about 75 minutes each). With 100 it
# is about 4 minutes each, or about a day for all 49 scenarios in 7 regions.
param_grid <- merge(scenarios[, c("scenario_id", "run_label", pars_02)],
                    data.frame(region = sircovid::regions("england"), stringsAsFactors = FALSE))
# The E3U scenarios are stored under the names in run_label, which step 7 checks
has_label <- !is.na(param_grid$run_label) & param_grid$run_label != ""
param_grid$scenario_id[has_label] <- param_grid$run_label[has_label]
param_grid$run_label <- NULL

for (i in seq_len(nrow(param_grid))) {
  orderly_run("03_simulations",
              parameters = c(as.list(param_grid[i, ]), param_iterations = n_iterations),
              use_draft = "newer")
}

################################################
# Step 6. Combine the regions
################################################
# Needs all 7 regions of a scenario. Also normally run on the cluster; only the 06 runs
# are then copied back.
for (i in seq_len(nrow(configs))) {
  pars <- c(as.list(configs[i, ]), param_iterations = n_iterations)
  # Daily means and 95% intervals, and totals for every iteration
  orderly_run("04_combine_simulations", parameters = pars, use_draft = "newer")
  # Vaccination over time
  orderly_run("05_combine_vaccinations", parameters = pars, use_draft = "newer")
  # The results of 04 without the large simulation files
  orderly_run("06_parsed_simulations", parameters = pars, use_draft = "newer")
}

################################################
# Step 7. Compare the scenarios
################################################
# From here on, everything is run locally, for the paper too. Quantities are calculated
# within each iteration first and summarised last, so intervals are for paired
# differences.

# First, list the scenarios that have runs in the orderly.yml of 07 to 10. This rewrites
# tracked files: if some scenarios were not run, undo it afterwards with
#   git checkout -- src/07_contrasts src/08_static_benchmark src/09_occupancy_at_interventions src/10_booster_feasibility
system2(file.path(R.home("bin"), "Rscript"),
        c("analysis/prepare_07_contrasts.R", paste0("--iterations=", n_iterations)))

# Totals, differences, ratios and per-person rates for every scenario; the split into
# population size, age structure and vaccines (Shapley values); vaccine coverage and Rt
orderly_run("07_contrasts",
            parameters = list(param_iterations = n_iterations),
            use_draft = "newer")
# How much of each excess follows from applying 2020 rates by age to the new population
orderly_run("08_static_benchmark",
            parameters = list(param_iterations = n_iterations),
            use_draft = "newer")
# Hospital beds occupied on the date of each historical intervention
orderly_run("09_occupancy_at_interventions",
            parameters = list(param_iterations = n_iterations),
            use_draft = "newer")
# Whether boosters are scheduled only for people who can have one, and doses left unused
orderly_run("10_booster_feasibility", use_draft = "newer")

################################################
# Step 8. Figures
################################################
# Each task writes the figure (PNG and PDF), its panels, and CSV files of the values
# plotted. Captions are at the top of each script.R; their numbers are for 2,000
# iterations.

# Fig. 1: England is ageing, and severe disease rises steeply with age
orderly_run("Fig01_Design_And_Demography",
            parameters = list(population_assumptions = "ONS_NHS_region_principal",
                              population_year = 2047,
                              param_iterations = n_iterations),
            use_draft = "newer")

# Fig. 2: the burden in 2047 compared with 2020
orderly_run("Fig02_Burden_Of_Ageing",
            parameters = list(param_iterations = n_iterations),
            use_draft = "newer")

# Fig. 3: what drives it: population size, age structure or vaccines
orderly_run("Fig03_Drivers_Of_Excess",
            parameters = list(param_iterations = n_iterations),
            use_draft = "newer")

# Fig. 4: how much more vaccine would help, and the SI table of scenarios C9 and C10
orderly_run("Fig04_Vaccine_Supply",
            parameters = list(param_iterations = n_iterations),
            use_draft = "newer")

# Fig. 5: the effect under other assumptions, and its SI table
orderly_run("Fig05_Robustness",
            parameters = list(param_iterations = n_iterations),
            use_draft = "newer")

# Supplementary figure: number of doses against priority order (C1 to C4)
orderly_run("0S8_Supply_Versus_Allocation",
            parameters = list(param_iterations = n_iterations),
            use_draft = "newer")

# The figure tasks of the first submission (Fig1_Population_Change to Fig6_Facetting) are
# still in src/ but are not part of this pipeline. submission_orderly_ids.txt lists the
# runs behind the submitted figures.
