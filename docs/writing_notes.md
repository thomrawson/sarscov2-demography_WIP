# Writing notes: things that must be said, and traps to avoid

Written from the planning chat; read it when drafting the manuscript, the SI and the response to
referees. Claude Code: read-only, but flag anything that belongs here in `docs/progress_log.md`
and the planning chat will add it. Each entry names the decision it comes from.

This is not a style guide. Everything here is a point where getting the wording wrong would be
inaccurate, would contradict our own data, or would hand a referee an avoidable objection.

---

## Traps: statements that would be wrong as usually phrased

**Contact data: intensity and structure must be stated together (D-008).** Reconnect participants
aged 70-74 report 4.82 contacts a day against POLYMOD's 7.82. Older people report *fewer* contacts
now. The normalised matrix nevertheless puts 70-74 at 1.25x POLYMOD, because overall intensity
fell about 22% and, within that smaller total, older adults hold a larger share than POLYMOD's
extrapolation assumed. Writing only "contemporary data show higher contact among older adults"
contradicts the raw data and Referee 1's own premise in R1.8, and reads as spin. Always give both
facts in the same breath.

**The "after Step 4" argument is withdrawn (D-007).** Do not write, anywhere, that most of the
excess burden accrues after restrictions were lifted. 82% of the excess deaths and 53% of the
excess admissions fall before 1 June 2021, while all three lockdowns were in force. The replacement
argument is in D-007: the modelling objection, the occupancy evidence, and an open concession that
a responsive policy would have averted part of the excess.

**The headline mechanism has changed (D-007).** Age composition accounts for about 70% of the
excess deaths and the vaccine allocation rule about 6% (23% of excess admissions). The submitted
claim that vaccine allocation dilution is the primary driver, amplified during Delta, is not
supported. Results, Abstract and Discussion need rewriting rather than renumbering. Note that the
"vaccine supply and timing" link is the JCVI queue against the scaled-by-age allocation, not the
effect of vaccination as a whole; B4 measures that.

**Ageing effect: say which reference (D-004).** The headline is 2047 against the 2020 population
under the same vaccine allocation rule (B1). The comparison against the observed 2020 rollout (A1)
is reported alongside it, and the difference between them is the allocation rule's own error.
Never quote one without saying which it is.

---

## Disclosures: things we must state plainly rather than let a referee find

**The vaccine queue was recalibrated after validation (D-002, D-003).** Uptake ceilings are now
observed first-dose and booster coverage by region and age, replacing fixed 80/90/95% assumptions
that sat below observed coverage. This changes results relative to the submission. Say so, and
report B1 against the historic baseline as the measure of the remaining error.

**Infection seeding is proportional to the population being simulated (D-005).** The SI already
specifies this; the submitted runs used the 2020 population in every scenario. Correcting it
increases the estimated effect of ageing on deaths. State it as a correction.

**Boosters: eligibility, interval and unused doses (D-006).** State the rule in full: a booster is
scheduled only for someone who completed the primary course at least the policy minimum earlier
(182 days, 91 days from 29 November 2021), surplus passes down the queue, and uptake ceilings are
respected. Name the minimum interval as the main cause of the higher unused totals in the
younger-first scenarios, and keep "stuck with an ineligible group" distinct from "supply exceeded
willing, eligible demand".

**E1's implied community-death probability (D-004 amendment, E1 guide).** The within-80+ solve
implies roughly 94% of 90-year-olds who needed hospital died without reaching it. That is real and
reflects 2020 care-home mortality, which sits inside this parameter because the model has no
care-home compartment. It is the number a referee is most likely to probe, so the limitation
should name it explicitly rather than describe it in general terms.

**Reconnect's 80+ row is thin (D-008).** 164 participants and 782 contacts: a genuine advance on
POLYMOD's zero, but the thinnest row in the matrix and the one the paper leans on hardest. Put the
counts in the R1.7 table and say so.

---

## Checkable facts worth quoting

- POLYMOD's per-capita contact rate is identical (15.909) for 70-74, 75-79 and 80+ — a clean
  demonstration of the copying artefact D1 fixes (R1.7, R3.3). (D-008)
- Contemporary contact intensity: 8.87 contacts per participant against POLYMOD's 11.74,
  eigenvalue ratio 0.78. This is the separation of intensity from structure that R1.5 asks for.
  (D-008)
- Natural immunity waning is 3 years in the code; SI Table S14 says 6. Fix the table, not the
  code: the fit is conditioned on 3 years. (revision plan, errors table)

---

## Framing

- The estimand is the demographic effect under the historical policy calendar. Say it in the
  Methods and repeat it in the Discussion.
- Frame the conclusion as burden that must be either absorbed as illness or averted by additional
  restriction, not as unavoidable burden. (D-007)
- Modelling a pandemic under contemporary contact intensity, or under adaptive intervention
  triggers, would require re-fitting transmission or a behavioural model respectively. Both are
  separate studies; say so rather than leaving the gap unexplained. (D-007, D-008)
- Claims are restricted to COVID-like respiratory pandemics; E2-E4 show how the conclusions depend
  on the age-severity gradient. (revision plan, editor's request)
