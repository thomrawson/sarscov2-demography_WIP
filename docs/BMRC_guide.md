# Running scenarios on BMRC

How to run any set of scenarios from `scenarios.csv` on the Oxford BMRC cluster, and what to bring
back. The first use is the Monte Carlo check (codebase change 4, D-004 point 1): scenarios
`A1,A2_scaled_by_age`, 2,000 iterations, all 7 regions.

What runs: `BMRC_submit.sh` submits four SLURM job arrays, each waiting for the previous one to
finish without errors:

| Step | Wrapper | Tasks for `A1,A2_scaled_by_age` |
| --- | --- | --- |
| 02_parameters | `BMRC_02_parameters_submission.R` | 2 (one per scenario) |
| 03_simulations | `BMRC_03_simulations_submission.R` | 14 (scenario x region) |
| 04_combine_simulations + 06_parsed_simulations | `BMRC_04_combine_simulations_submission.R` | 2 |
| 05_combine_vaccinations | `BMRC_05_combine_vaccinations_submission.R` | 2 |

Every task is its own R process, so sircovid's matrix cache is never shared between scenarios.
Iterations are fixed at 2,000 in the wrappers. Seeds are explicit (per region, iteration and
epoch), so a rerun gives identical results.

## 1. On your laptop: push the code

```
git push origin revision
```

## 2. On BMRC: update the repo

```
cd <your copy of sarscov2-demography_WIP>
git fetch origin
git checkout revision
git pull
git log --oneline -1        # should match the latest commit on your laptop
```

## 3. On BMRC: check the environment (once)

Load R as the job scripts will (`module load R`), then:

```
module load R
Rscript -e 'cat(R.version.string, "\n"); for (p in c("sircovid", "spimalot", "dust", "mcstate", "orderly1")) cat(p, as.character(packageVersion(p)), "\n")'
```

Expected: sircovid 0.15.1, spimalot 0.8.24, dust 0.15.3, mcstate 0.9.14. The submitted runs used
R 4.3.2 on BMRC with the same sircovid and spimalot, so a different R version there is fine. If a
package version differs, stop and tell Claude Code before submitting.

02_parameters needs the `00_population_projections` and `01_parsed_data` runs that are already on
BMRC from the first submission. Check they are there:

```
ls archive/00_population_projections archive/01_parsed_data draft/00_population_projections draft/01_parsed_data 2>/dev/null
```

## 4. SLURM settings (already set; check once)

`BMRC_submit.sh` is set up like your existing job scripts: account `mills.prj`, partition
`himem`, 2 CPUs, `module load R`, logs in `slurm_outputs/`. For each step it writes a job script
in that same form (`slurm_outputs/covid2047_<step>.sh`) and submits it with `sbatch`, so you can
read exactly what was submitted. Memory per task: 8 GB for 02, 64 GB for 03, 96 GB for 04 + 06,
32 GB for 05. No time limit is set (the partition default applies, as in your scripts); a
2,000-iteration 03 task takes about 75 minutes on the laptop.

To change any of these, edit the block at the top of `BMRC_submit.sh` marked "BMRC settings".
If you change them, tell Claude Code the values so the committed version stays in step.

## 5. On BMRC: dry run, then submit

Dry run (prints the task count; nothing is submitted):

```
module load R
Rscript BMRC_03_simulations_submission.R NA A1,A2_scaled_by_age     # expect "14 tasks"
```

Submit, from the repo root on a login node:

```
bash BMRC_submit.sh "A1,A2_scaled_by_age"
```

It prints the task counts (2, 14, 2, 2) and the four job IDs. It stops before submitting anything
if a scenario ID is misspelt or not `ready` in `scenarios.csv`.

## 6. On BMRC: monitor

```
squeue -u $USER
sacct -j <03 job id> --format=JobID,State,Elapsed,MaxRSS
```

Logs are in `slurm_outputs/`, one file per task, named `covid2047_<step>_<job>_<task>.out`. If a
step fails, the steps after it stay pending with reason `DependencyNeverSatisfied`: cancel them
(`scancel <job id>`), look at the log of the failed task, fix the cause (usually memory), and
resubmit. Resubmitting the whole thing is safe: seeds are explicit, so finished runs would be
reproduced exactly.

## 7. Copy back to your laptop

Only the `06_parsed_simulations` runs are needed. Each holds the daily summaries (about 5 MB) and,
for runs made with the current step 04, the per-draw files `per_draw_summary.rds`,
`per_draw_coverage.rds` and `per_draw_rt_england.rds` (roughly 40 MB in all per scenario at
2,000 iterations). On BMRC, find their IDs (newest first):

```
ls -t draft/06_parsed_simulations | head -4
cat draft/06_parsed_simulations/<id>/parameters.txt   # check scenario and param_iterations: 2000
```

Copy each folder, whole, into the laptop repo's `draft/06_parsed_simulations/`, for example
from the laptop:

```
scp -r <user>@<bmrc host>:<repo path>/draft/06_parsed_simulations/<id> draft/06_parsed_simulations/
```

Leave everything else on BMRC, and do not delete the `03_simulations` drafts there. The Monte
Carlo check jobs were submitted before step 04 collected the per-draw files, so their 06 runs do
not contain them; 04 + 06 can be re-run later from the same 03 drafts (BMRC_04 wrapper only) to
add them, without re-running the simulations.

## 8. Paste back to Claude Code

1. The two `06_parsed_simulations` IDs (A1 and A2_scaled_by_age).
2. The output of `sacct -j <job id> --format=JobID,State,Elapsed,MaxRSS` for the 03 and 04
   jobs: needed to set time and memory for the production runs.
3. Any errors from `slurm_outputs/`.

Claude Code then runs `Rscript analysis/mc_check.R`, which compares the new runs with the
submitted 50,000-iteration runs (A1: 06 `20260630-043809-1a10d56c`; scaled by age, principal 2047:
06 `20260629-180839-9900efd8`) and writes `handoff/mc_check_summary.csv` and
`handoff/mc_check_daily_edges.csv`.
