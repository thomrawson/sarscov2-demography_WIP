# COVID 2047 revision: instructions for Claude Code

This repo models how England's ageing population (ONS projections to 2047) changes the burden
of a COVID-19-like pandemic, using the sircovid "lancelot" model fitted in Perez-Guzman et al. (2023).
The paper is in major revision at Nature Health. The full revision plan, with scenario IDs
(A1, B3, C2, D1, E2, G1, ...), is imported below. Treat it as the source of truth for what to build.

Scope: the calibrated England replay only. Do not add new model mechanisms (adaptive NPI
triggers, new compartments, stylised pathogen models). The only new hooks are the contact-matrix
and severity overrides and the vaccine schedule builder described in the plan.

@docs/revision_plan.md

## Repositories

- This repo (`sarscov2-demography_WIP`) is the working repo. All development happens here.
- `../sarscov2-pandemic-ageing` is the cleaned public repo. Its core tasks 00-06 match this one.
  Do not edit it until Thom says to port the finished changes.

## Environment

- Windows, R 4.5.2. Pinned packages: sircovid 0.15.1, spimalot 0.8.24, dust 0.15.3,
  mcstate 0.9.14, orderly1, socialmixr. Never install, update or remove R packages without asking.
- Run R with `Rscript -e "..."` or `Rscript path/to/file.R`. If `Rscript` is not found, ask Thom
  for the path to R's `bin` folder instead of guessing.
- The repo sits in OneDrive. Avoid creating thousands of small files; keep big outputs in
  orderly `archive/` or `draft/` (both gitignored).
- Production runs (2,000 iterations from now on, all regions) happen on Oxford BMRC via the
  `BMRC_*.R` SLURM wrappers. Thom submits them. Never try to reach BMRC.

## Pipeline (orderly1)

- `src/00_population_projections` ONS projections -> `ONS_population_projections.rds`
  (reads 80-84, 85-89, 90+ and sums them into 80+).
- `src/01_parsed_data` fitted posterior (`severity_fits_parameters.rds`, 1,000 draws) and data.
- `src/02_parameters` builds one baseline per region. Scenario logic is in `R/baseline.R`
  (`create_baseline()`) and `R/transform.R` (`make_transform()`, `stage_parameters()`).
- `src/03_simulations` runs one region; iteration i uses posterior row ((i - 1) mod 1000) + 1.
  Its `orderly.yml` finds the matching 02 run with a `latest(parameter:... == ...)` query:
  every new scenario argument must be added to 02 and 03 parameters AND to that query.
- `src/04_combine_simulations`, `05_combine_vaccinations`, `06_parsed_simulations` combine outputs.
- `Fig*` tasks make the manuscript figures. `run.R` shows the intended call sequence.

## Rules

1. Work on the `revision` branch. Never commit to `main`. Ask before every commit and show
   the diff summary first. One mechanism per commit.
2. Before editing more than one file, describe the plan and wait for agreement.
3. Never delete, move or overwrite anything in `archive/`, `draft/`, `orderly.sqlite`,
   `.RData` or `src/*/pars`. Ask before deleting any file.
4. Ask before running anything expected to take more than about 10 minutes.
5. One scenario per R process. sircovid caches transmission matrices by region name only and
   ignores population, so two scenarios in one session silently share a matrix. If a loop is
   unavoidable, call `sircovid:::clear_cache()` between scenarios.
6. Refactors must reproduce existing results exactly on the dev configuration before any new
   feature is added (e.g. the three existing vaccine rules give identical schedules).
7. Do not add random draws to the simulation loop without explicit seeds: dust seeds from R's
   RNG when `seed = NULL`, so any extra draw breaks the pairing between scenarios.
8. No new package dependencies without asking. Match the existing tidyverse style.
9. `docs/revision_plan.md` is a read-only snapshot of the plan kept on claude.ai. Never edit it;
   report progress in commit messages and to Thom instead.

## Dev configuration (use for every test)

- Region `south_west`, `param_iterations = 20`, `deterministic = FALSE`.
- Compare against the matching existing scenario, not against memory.

## Verified facts about the model (sircovid 0.15.1 source)

- The transmission matrix is a plain model input: override `p$m` (19 x 19) after
  `sircovid::lancelot_parameters()` returns. The CHW row and column are not zero: sircovid fills
  them with the mean of the worker-age columns. CHW has zero population here, so dynamics are
  unaffected; the override must copy sircovid's construction for those rows and columns.
- POLYMOD UK has 22 participants aged 70-74, 8 aged 75-79 and none aged 80+, so finer older
  bands cannot be estimated from it. D2 (a finer POLYMOD rebuild) was dropped from the plan;
  older-age contact resolution comes from Reconnect in D1.
- POLYMOD is built with age limits up to 70; the 70+ per-capita rate is copied to 70-74,
  75-79 and 80+ after the reciprocity correction (`sircovid_transmission_matrix()`).
- Transmission over time is `p$beta_step` (one value per 0.25-day step). To change it mid-run:
  `mod$update_state(pars = p, set_initial_state = FALSE)`. Without the flag dust resets state.
- `vaccine_progression_rate` accepts an age group x vaccine class matrix.
- `rel_susceptibility`, `rel_p_sympt`, `rel_p_hosp_if_sympt`, `rel_p_death`, `rel_infectivity`
  are age group x strain x vaccine class arrays.
- `vaccine_schedule_future()` gives dose 2 after `mean_days_between_doses` (77 days here) and
  allocates boosters with no link to dose-2 timing; undelivered doses roll over because
  `vaccine_catchup_fraction = 1`.
- `lancelot_Rt()` uses the variant-specific `rel_gamma` durations.
- Age-specific model states exist: `D_hosp`, `D_non_hosp`, `cum_admit_by_age`,
  `cum_infections_disag`, `cum_n_vaccinated`. Confirm names with `names(info$index)`.
- The model runs in 6 epochs (variant and dose-class changes); state is carried between them
  with `transform_state()`. Any per-run state you add must survive those restarts.
- Severity age multipliers live in the severity inputs built in `02_parameters`; the 80+ class
  is one group, but `00_population_projections` reads 80-84, 85-89 and 90+ before summing.
- Natural immunity waning is 3 years in code (`natural_waning_rate`).

## Outputs to hand back

Per-draw summaries and `scenario_summaries.csv` (see plan, codebase changes 5-6) are the only
files that need to go back to the planning chat. Keep them small and tidy.
