# COVID 2047 revision: instructions for Claude Code

This repo models how England's ageing population (ONS projections to 2047) changes the burden
of a COVID-19-like pandemic, using the sircovid "lancelot" model fitted in Perez-Guzman et al. (2023).
The paper is in major revision at Nature Health. The full revision plan, with scenario IDs
(A1, B3, C2, D1, E2, G1, ...), is imported below. Treat it as the source of truth for what to build,
except where `docs/decisions.md` (also imported below) says otherwise: a numbered decision there
overrides the plan.

Scope: the calibrated England replay only. Do not add new model mechanisms (adaptive NPI
triggers, new compartments, stylised pathogen models). The only new hooks are the contact-matrix
and severity overrides and the vaccine schedule builder described in the plan.

@docs/revision_plan.md

@docs/decisions.md

## Working with the planning chat

Thom splits the work between a planning chat on claude.ai (project manager) and you
(implementation). The planning chat can read files in this repo folder but cannot run git or R.
Four files carry information between the two:

- `docs/decisions.md`: numbered decisions (D-001, D-002, ...) written from the planning side
  and approved by Thom. Read-only for you. If a decision conflicts with `revision_plan.md`, follow
  the decision. If a decision is unclear or seems wrong once you look at the code, say so to Thom
  and wait. Do not interpret your way around it.
- `docs/progress_log.md`: written by you. Append one entry (newest at the bottom) after every
  commit or finished task, using the template at the top of that file: date, commit hash(es),
  decision or plan item, what changed, tests and results with key numbers, deviations, open
  questions for Thom. Keep each entry short and factual. Include the log entry in the same commit
  as the change it describes, or in the next docs commit. Never rewrite earlier entries;
  correct them with a new entry.
- `handoff/` (top level, tracked in git): copies of small result files for the planning chat to
  read directly, for example B1/C4 comparison tables, `per_draw_coverage.csv` or
  `scenario_summaries.csv`. Orderly outputs stay in `draft/`/`archive/`; copy only what the
  planning chat needs into `handoff/`, as CSV under ~5 MB, with the source orderly ID in the
  file name or the log entry.
- `docs/writing_notes.md`: written from the planning side. Read-only for you. It collects the
  points that must appear in the manuscript, SI or referee responses, and the wording traps that
  would misstate our own results, each tagged with the decision it comes from. You do not act on
  it, but if a test or a result you produce contradicts something in it, or adds a point that
  belongs there, say so in `docs/progress_log.md` and to Thom so the planning chat can update it.

Thom only needs to tell the planning chat that a task is finished; it reads the log itself.
`submission_orderly_ids.txt` (repo root) records which orderly runs produced each figure in the
first submission. Use it when a regression test needs the submitted results.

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
9. `docs/revision_plan.md`, `docs/decisions.md` and `docs/writing_notes.md` are written from the
   planning side. Never edit them. Report progress in `docs/progress_log.md`, in commit messages and to Thom.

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
- Stochastic runs deliver slightly more vaccine doses than scheduled (coverage 0.4-0.9 points
  above the schedule): sircovid carries a step's shortfall forward but never deducts a step's
  random over-delivery. This applies to every scenario, including the submitted results. Leave it
  as is and report the coverage the model actually delivered.
- The JCVI queue's original uptake ceilings (80% for 15-39, 90% for 40-49, 95% for 50+) sit below
  observed coverage. The 2020 queue target also allocated doses to empty care-home groups. Both
  are addressed by D-001.

## Outputs to hand back

Per-draw summaries, `scenario_summaries.csv` (see plan, codebase changes 5-6) and validation
tables go in `handoff/` for the planning chat to read. Keep them small and tidy.
