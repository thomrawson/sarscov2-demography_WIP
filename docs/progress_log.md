# Progress log (COVID 2047 revision)

Written by Claude Code and read by the planning chat on claude.ai. Append one entry per commit or
finished task, newest at the bottom. Never edit earlier entries; correct them with a new entry.
Keep entries short and factual, and put key numbers in, so the planning chat needs nothing pasted.

Template:

```
## YYYY-MM-DD: <short title>
- Commits: <hash> <one-line message> (one line per commit)
- Implements: <decision ID and/or plan item, e.g. D-001, codebase change 3, scenario B1>
- Changed: <files/functions, one line each>
- Tests (dev config: south_west, 20 iterations, stochastic): <what was compared, result, key numbers>
- Outputs: <files copied to handoff/, with source orderly IDs>
- Deviations from plan/decision: <none, or what and why>
- Open questions for Thom: <none, or list>
- Next: <next item>
```

---

## 2026-12-14: Phase 1 changes 1, 2, 8, 9 (transcribed by the planning chat from Claude Code's report)
- Commits (branch `revision`, not pushed):
  - 402f4c0 Docs: updated CLAUDE.md and revision_plan.md
  - 4b535f3 Vaccine supply x allocation, build_schedule(), Q2; old rules retired
  - a0a92ff Contact hook, contact_assumptions (D2 removed)
  - 2cf27ac Severity hook, severity_assumptions
  - 082d67c scenarios.csv (31 runs, 19 ready) and registry-driven SLURM wrappers
  - 5ca142a Per-draw final coverage by age and dose (per_draw_coverage.csv)
- Implements: codebase changes 1, 2, 8, 9; B1 first look.
- Tests: old-code vaccine schedules and whole baselines identical for all 7 regions; central
  simulation identical. Contact and severity hooks give output identical to unhooked runs, and their
  defaults match the old code. Wrappers dry-run correctly (19 tasks each for 02/04/05, 133 for 03). Labelled
  run identical to old code. Coverage output checked against the schedules for central, C1 and B1.
- B1 (South West, thousands of doses): observed 4,659 / 4,391 / 3,610 (dose 1 / dose 2 /
  booster); queue 4,214 / 4,214 / 3,610; shortfall 445 / 177 / 0. Causes: uptake ceilings below
  observed coverage, and the 2020 target allocating to empty care-home groups (80+ queue
  coverage 87%). Both are addressed by D-001.
- Note: model coverage sits 0.4-0.9 points above the schedule (sircovid over-delivery, all scenarios).
- Not done: run.R and the Fig1/Fig4/Fig5 configs still use vaccine_assumptions.
- Next: D-001 (two commits), then run.R/Fig configs, then explicit seeds (change 3) before
  any production submission. Do not submit the wrappers until seeds are in.
