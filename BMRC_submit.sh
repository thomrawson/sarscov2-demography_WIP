#!/bin/bash
## Submit the simulation pipeline for a set of scenarios on BMRC (SLURM).
## Each step is a job array that starts only when the previous one has
## finished without errors: 02_parameters -> 03_simulations -> 04 + 06
## (combine and parse) and 05 (combine vaccinations).
##
## Usage, from the repo root on a BMRC login node:
##   bash BMRC_submit.sh "A1,A2_scaled_by_age"
## Scenario IDs come from scenarios.csv (only rows with ready = TRUE run).
## See docs/BMRC_guide.md for the full procedure.

set -euo pipefail

SCENARIOS="${1:?give a comma-separated list of scenario IDs, e.g. A1,A2_scaled_by_age}"

## ---- BMRC settings (from Thom's existing job scripts; edit if needed) -----
ACCOUNT="mills.prj"                    # sbatch -A
PARTITION="himem"                      # sbatch -p
CPUS=2                                 # sbatch -c
R_SETUP="module load R"                # run inside every job before Rscript
LOGDIR="slurm_outputs"                 # sbatch -o folder
## Memory per task, and an optional time limit ("" = the partition's default,
## as in the existing job scripts). Local timings for scale: 02 about 30 s;
## 03 about 75 min per 2,000 iterations; 04 loads all 7 regions x 2,000
## iterations at once.
MEM_02="8G";  TIME_02=""
MEM_03="64G"; TIME_03=""
MEM_04="96G"; TIME_04=""
MEM_05="32G"; TIME_05=""
## --------------------------------------------------------------------------

mkdir -p "$LOGDIR"
eval "$R_SETUP"

## Clean the IDs (strip spaces, including non-breaking ones from copy-paste)
## and stop if any is unknown or not ready
SCENARIOS=$(Rscript -e 'ids <- trimws(strsplit(commandArgs(TRUE)[1], ",")[[1]], whitespace = "[\\h\\v]"); ids <- ids[ids != ""]; s <- read.csv("scenarios.csv"); bad <- setdiff(ids, s$scenario_id[s$ready]); if (length(bad)) { message("Not in scenarios.csv, or not ready: ", paste(bad, collapse = ", ")); quit(status = 1) }; cat(paste(ids, collapse = ","))' "$SCENARIOS")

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

## Each step is written as a small bash job script in the same form as the
## existing BMRC scripts (#SBATCH lines, module load, Rscript), kept in
## $LOGDIR for reference, and submitted with its dependency.
submit() {  # name, array size, time, memory, dependency, wrapper
  local job="$LOGDIR/covid2047_$1.sh"
  {
    echo "#!/bin/bash"
    echo "#SBATCH -A $ACCOUNT"
    echo "#SBATCH -J covid2047_$1"
    echo "#SBATCH -o $LOGDIR/covid2047_$1_%A_%a.out"
    echo "#SBATCH -c $CPUS"
    echo "#SBATCH --mem=$4"
    echo "#SBATCH -p $PARTITION"
    echo "#SBATCH --array=1-$2"
    if [ -n "$3" ]; then echo "#SBATCH --time=$3"; fi
    echo ""
    echo "$R_SETUP"
    echo ""
    echo "Rscript $6 \$SLURM_ARRAY_TASK_ID $SCENARIOS"
  } > "$job"
  if [ -n "$5" ]; then
    sbatch --parsable --dependency=afterok:"$5" "$job"
  else
    sbatch --parsable "$job"
  fi
}

J02=$(submit 02 "$N02" "$TIME_02" "$MEM_02" ""     BMRC_02_parameters_submission.R)
J03=$(submit 03 "$N03" "$TIME_03" "$MEM_03" "$J02" BMRC_03_simulations_submission.R)
J04=$(submit 04 "$N04" "$TIME_04" "$MEM_04" "$J03" BMRC_04_combine_simulations_submission.R)
J05=$(submit 05 "$N05" "$TIME_05" "$MEM_05" "$J03" BMRC_05_combine_vaccinations_submission.R)

echo "Submitted: 02 = $J02, 03 = $J03, 04+06 = $J04, 05 = $J05"
echo "Logs in $LOGDIR/. Check progress with: squeue -u \$USER"
