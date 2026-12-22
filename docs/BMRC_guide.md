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

---

## 9. The E2 and E3 re-runs (submitted 20 December 2026)

Six scenarios: **E2 moves its susceptibility reduction from 55+ to 50+** (D-010 amendment 2) and
**E3 switches to the deflated severity curve** (D-010 amendment 3). The undeflated E3 stays as the
reported sensitivity under the new IDs `E3U_2020`, `E3U_2020_jcvi` and `E3U_2047`, which point at
the existing 06 runs `20261220-132213-*`, so they must NOT be re-run.

### Step by step

1. **On the laptop** (Claude Code has already committed the code; Thom pushes):

   ```
   git push origin revision
   ```

2. **On BMRC**, update the repo and check you are on the right commit:

   ```
   cd <your copy of sarscov2-demography_WIP>
   git fetch origin && git checkout revision && git pull
   git log --oneline -3
   ```

   The top commit should be the E3 deflation one. If `git pull` reports local changes to
   `orderly.sqlite`, discard them (`git checkout -- orderly.sqlite`): BMRC keeps its own database.

3. **Dry run** - prints task counts, submits nothing:

   ```
   module load R
   bash -c 'IDS="E2_2020,E2_2020_jcvi,E2_2047,E3_2020,E3_2020_jcvi,E3_2047"
   for f in 02_parameters 03_simulations 04_combine_simulations 05_combine_vaccinations; do
     Rscript BMRC_${f}_submission.R NA "$IDS"; done'
   ```

   Expect exactly **6, 42, 6, 6**. Any other number means the registry on BMRC is not the one
   tested here - stop and check the commit.

4. **Submit** from the repo root on a login node:

   ```
   bash BMRC_submit.sh "E2_2020,E2_2020_jcvi,E2_2047,E3_2020,E3_2020_jcvi,E3_2047"
   ```

   It prints `Tasks: 02 = 6, 03 = 42, 04+06 = 6, 05 = 6` and four job IDs. Note them down. The 03
   array is the long one: about 75 minutes a task at 2,000 iterations, 42 tasks.

5. **Monitor**:

   ```
   squeue -u $USER
   sacct -j <03 job id> --format=JobID,State,Elapsed,MaxRSS
   ```

   If 03 fails on memory, raise `MEM_03` in `BMRC_submit.sh` and resubmit; seeds are explicit, so
   anything already finished is reproduced exactly.

6. **Copy back** the six `06_parsed_simulations` folders, whole, into the laptop repo's
   `draft/06_parsed_simulations/`, as in section 7. Check each one's `parameters.txt` shows
   `param_iterations: 2000` and the expected `severity_assumptions`
   (`flu_ushape_deflated` for the three E3 runs) and `contact_assumptions`
   (`flu_2009_susceptibility` for the three E2 runs).

7. **Tell Claude Code** the six IDs. It then regenerates the 07-10 configs (the deflated E3 is
   left out of them until these runs exist) and re-runs 07, 08, 09 and 10 locally over all 43
   scenarios.

### What is superseded once these land

| Scenario | Superseded 06 run (55+ build) |
| --- | --- |
| E2_2020 | 20261220-132213-02f67981 |
| E2_2020_jcvi | 20261220-132213-02b08eb5 |
| E2_2047 | 20261220-132213-03034309 |

The three E3 runs of the same batch are NOT superseded: they are now the undeflated sensitivity
and keep their outputs under the new IDs.

| Scenario | Its existing 06 run (undeflated curve) |
| --- | --- |
| E3U_2020 | 20261220-132212-fd93c05c |
| E3U_2020_jcvi | 20261220-132213-63be390e |
| E3U_2047 | 20261220-132213-061ce821 |

---

## 10. Vaccine scenarios C2-C10 (D-012 and the under-50s-first change, December 2026)

One submission: C5-C10 are new; C2, C3 and C4 are re-runs with a corrected under-50s-first order
(under-50s, ages 15-49, ahead of 50-69s; ages 5-14 vaccinated as under oldest first). Their earlier
runs stay on BMRC but are superseded.

1. **Laptop:**

   ```
   git push origin revision
   ```

2. **BMRC**, on a login node, in the repo folder:

   ```
   git fetch origin && git checkout revision && git pull
   git log --oneline -5
   grep -c "child_bands" src/02_parameters/R/schedule.R
   ```

   The top line must be "Under-50s-first order: ages 5-14 vaccinated as under oldest first", and
   `grep` must print 6. If `git pull` complains about `orderly.sqlite`, follow section 9, step 2.
3. **Dry run** (submits nothing). Expect **9, 63, 9, 9**. "NAs introduced by coercion" is normal:

   ```
   module load R
   bash -c 'IDS="C2,C3,C4,C5,C6,C7,C8,C9,C10"
   for f in 02_parameters 03_simulations 04_combine_simulations 05_combine_vaccinations; do
     Rscript BMRC_${f}_submission.R NA "$IDS"; done'
   ```

4. **Submit** from the repo root, and note the four job IDs it prints:

   ```
   bash BMRC_submit.sh "C2,C3,C4,C5,C6,C7,C8,C9,C10"
   ```

   Do not pull or change the repo on BMRC until all jobs have finished.
5. **Check progress:**

   ```
   squeue -u $USER
   sacct -j <02 job>,<03 job>,<04 job>,<05 job> --format=JobID,State,Elapsed,MaxRSS
   ```

6. **Check the inputs once 03 is running.** Every 03 job must read a 02 run made by this submission:

   ```
   grep -ho "02_parameters@[0-9a-f-]*" slurm_outputs/covid2047_03_<03 job>_*.out | sort | uniq -c
   ```

   Expect 9 IDs, all dated today, 7 times each once all 63 have started. Each step takes the
   newest finished run with matching settings, so an old date means stop and tell Claude Code.
   Steps start only if every task of the step before succeeded. If one fails, the later ones stay
   in the queue as `DependencyNeverSatisfied`: cancel those and ask before resubmitting. Never
   submit 04 or 05 by hand for C2, C3 or C4 while any 03 task is missing, because they would
   use the old run for that region.
7. **Copy back** the nine new `06_parsed_simulations` folders, whole (section 7), and tell Claude
   Code their IDs. The `02_parameters` folders are not needed: the same nine were built locally.
