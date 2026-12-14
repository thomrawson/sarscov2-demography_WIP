#!/bin/bash
## Submit the simulation pipeline for a set of scenarios on BMRC (SLURM).
## Each step is a job array that starts only when the previous one has
## finished without errors: 02_parameters -> 03_simulations -> 04 + 06
## (combine and parse) and 05 (combine vaccinations).
##
## Usage, from the repo root on BMRC:
##   bash BMRC_submit.sh "A1,A2_scaled_by_age"
## Scenario IDs come from scenarios.csv (only rows with ready = TRUE run).
## See docs/BMRC_guide.md for the full procedure.

set -euo pipefail

SCENARIOS="${1:?give a comma-separated list of scenario IDs, e.g. A1,A2_scaled_by_age}"

## ---- EDIT these to match your usual BMRC set-up --------------------------
PARTITION="short"                      # SLURM partition
R_SETUP="module load R/4.5.2"          # whatever makes Rscript (R 4.5.2 with the pinned packages) available
TIME_02="01:00:00"; MEM_02="8G"        # 02_parameters: about 30 s each locally
TIME_03="24:00:00"; MEM_03="16G"       # 03_simulations: about 75 min per 2,000 iterations locally
TIME_04="12:00:00"; MEM_04="96G"       # 04 + 06: loads all 7 regions x 2,000 iterations
TIME_05="06:00:00"; MEM_05="32G"       # 05_combine_vaccinations
## --------------------------------------------------------------------------

LOGDIR="slurm_logs"
mkdir -p "$LOGDIR"
eval "$R_SETUP"

## Stop if any scenario ID is unknown or not ready
Rscript -e 'ids <- strsplit(commandArgs(TRUE)[1], ",")[[1]]; s <- read.csv("scenarios.csv"); bad <- setdiff(ids, s$scenario_id[s$ready]); if (length(bad)) { message("Not in scenarios.csv, or not ready: ", paste(bad, collapse = ", ")); quit(status = 1) }' "$SCENARIOS"

count_tasks() {
  Rscript "$1" NA "$SCENARIOS" | awk '{print $1}'
}
N02=$(count_tasks BMRC_02_parameters_submission.R)
N03=$(count_tasks BMRC_03_simulations_submission.R)
N04=$(count_tasks BMRC_04_combine_simulations_submission.R)
N05=$(count_tasks BMRC_05_combine_vaccinations_submission.R)
echo "Scenarios: $SCENARIOS"
echo "Tasks: 02 = $N02, 03 = $N03, 04+06 = $N04, 05 = $N05"
if [ "$N02" -eq 0 ]; then
  echo "No ready scenarios match; check the IDs and the ready column of scenarios.csv" >&2
  exit 1
fi

submit() {  # name, array size, time, memory, dependency, wrapper
  local dep=""
  if [ -n "$5" ]; then dep="--dependency=afterok:$5"; fi
  sbatch --parsable --job-name="covid2047_$1" --partition="$PARTITION" \
    --array=1-"$2" --time="$3" --mem="$4" $dep \
    --output="$LOGDIR/$1_%A_%a.out" \
    --wrap="$R_SETUP; Rscript $6 \$SLURM_ARRAY_TASK_ID $SCENARIOS"
}

J02=$(submit 02 "$N02" "$TIME_02" "$MEM_02" ""     BMRC_02_parameters_submission.R)
J03=$(submit 03 "$N03" "$TIME_03" "$MEM_03" "$J02" BMRC_03_simulations_submission.R)
J04=$(submit 04 "$N04" "$TIME_04" "$MEM_04" "$J03" BMRC_04_combine_simulations_submission.R)
J05=$(submit 05 "$N05" "$TIME_05" "$MEM_05" "$J03" BMRC_05_combine_vaccinations_submission.R)

echo "Submitted: 02 = $J02, 03 = $J03, 04+06 = $J04, 05 = $J05"
echo "Logs in $LOGDIR/. Check progress with: squeue -u \$USER"
