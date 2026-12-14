#!/usr/bin/env Rscript

## SLURM array wrapper: reads the scenario registry (scenarios.csv).
## Usage: Rscript <this file> <task_id> [scenario_ids]
##   scenario_ids: optional comma-separated subset, e.g. "A1,A2_central".
##   Run without a task_id to print the number of tasks (the array size).
## Only rows with ready = TRUE are run.

args <- commandArgs(trailingOnly = TRUE)
task_id <- as.integer(args[1])
param_iterations <- 2000L

scenarios <- read.csv("scenarios.csv", stringsAsFactors = FALSE)
scenarios <- scenarios[scenarios$ready, ]
if (length(args) > 1) {
  ## IDs are trimmed of spaces (including non-breaking spaces from copy-paste);
  ## an unknown or not-ready ID stops the run instead of being dropped
  ids <- trimws(strsplit(args[2], ",")[[1]], whitespace = "[\\h\\v]")
  ids <- ids[ids != ""]
  unknown <- setdiff(ids, scenarios$scenario_id)
  if (length(unknown)) stop("Not in scenarios.csv, or not ready: ", paste(unknown, collapse = ", "))
  scenarios <- scenarios[scenarios$scenario_id %in% ids, ]
  message("Scenarios: ", paste(scenarios$scenario_id, collapse = ", "))
}

pars_02 <- c("assumptions", "deterministic", "population_assumptions",
             "population_year", "vaccine_supply", "vaccine_allocation",
             "contact_assumptions", "severity_assumptions")
## One task per scenario x region
regions <- sircovid:::regions("england")
param_grid <- merge(scenarios[, c("scenario_id", pars_02)],
                    data.frame(region = regions, stringsAsFactors = FALSE))
param_grid$param_iterations <- param_iterations

if (is.na(task_id)) {
  cat(nrow(param_grid), "tasks\n")
  quit(save = "no")
}
if (task_id > nrow(param_grid)) {
  stop("Task ID exceeds number of parameter combinations")
}
pars <- as.list(param_grid[task_id, ])

library(orderly1)
orderly_run("03_simulations", parameters = pars, use_draft = "newer")
