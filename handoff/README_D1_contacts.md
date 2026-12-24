# D1: Reconnect contact matrices (handoff files)

Written by Claude Code, 2026-12-18. Decisions: D-008 and its amendment of 2026-12-17.

## What the D1 arm is, and what it is not

The override matrix is **R-matched** to the fitted 2020 baseline: one scalar, computed per region
on the 2020 population, makes the model's R under Reconnect equal to its R under POLYMOD, exactly.

**It is not a validated replay of the observed epidemic, and must not be described as one.** One
scalar can fix one quantity. In the dev configuration (south_west, 20 draws) Reconnect C in the
2020 population reproduces deaths closely but not the rest:

| 2020, Reconnect C / POLYMOD | value |
|---|---|
| all deaths | 1.02 (0.85-1.23) |
| hospital deaths | 1.04 (0.87-1.27) |
| admissions | 1.11 (0.96-1.24) |
| infections | 1.12 (1.04-1.20) |

The admissions and infection gaps are the mixing structure, not a calibration error, and they do
not shrink with more draws. Accurate wording: "R-matched to the fitted baseline"; inaccurate:
"reproduces the observed epidemic", "validated replay", "calibrated to 2020".

## Files

| File | What it holds |
|---|---|
| `D1_survey_participants_by_age.csv` | Participants and contacts by age, Reconnect and POLYMOD UK (the R1.7 table) |
| `D1_contact_intensity_vs_polymod.csv` | Per-capita contact rate by age, raw and normalised, treatments C and A |
| `D1_normalisation_scalars_production.csv` | Per-region scalars for all contacts (treatment C), as used in production. **Use this one** |
| `D1_normalisation_scalars.csv` | Earlier per-region scalars. The all-contacts rows (`C_empirical`, `C_population_share`) are SUPERSEDED, see below; the `A_individual` rows still apply |
| `D1_dev_config_south_west_20_draws.csv` | Dev-configuration ratios, South West and London |
| `D1_attack_rate_by_age_dev_config.csv` | Attack rate by age and the ageing multiplier, POLYMOD vs Reconnect |
| `D1_within_band_weights.csv` | Contacts available for the within-band mix, by participant band |
| `D1_within_band_mix_by_participant_age.csv` | The global mix against mixes from under-50 and 50+ participants |
| `D1_within_band_mix_matrix_effect.csv` | What conditioning the mix on participant age does to the matrix |
| `D1_audit_*.csv` | The 2026-12-17/18 audit: static checks, population dependence, R and ageing |

## Superseded, do not quote

Any D1 ageing ratio from before 2026-12-18 (the figures 3.64 and 5.09 for all deaths). Those runs
built the two arms by different contact-projection methods. See the progress log for 2026-12-18.

The all-contacts rows of `D1_normalisation_scalars.csv`. They were calculated before the within-band age mix
was made conditional on participant age (commit 582a3f8, D-008 amendment 4), and no production run used them.
They are replaced by `D1_normalisation_scalars_production.csv` (2026-12-24). The old file is kept as a record.
