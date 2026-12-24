# Writing notes: things that must be said, and traps to avoid

Written from the planning chat; read it when drafting the manuscript, the SI and the response to
referees. Claude Code: read-only, but flag anything that belongs here in `docs/progress_log.md`
and the planning chat will add it. Each entry names the decision it comes from.

This is not a style guide. Everything here is a point where getting the wording wrong would be
inaccurate, would contradict our own data, or would hand a referee an avoidable objection. The first
section sets the message hierarchy; the last holds the figure plan, deferred until the production
runs are done.

---

## Key messages, in the order they should carry the paper

Agreed 2026-12-20. The abstract, the Results order and the Discussion should all follow this
hierarchy. Messages 2 and 3 are the ones currently under-sold and should gain prominence in the
rewrite.

**Do not lead with the decomposition.** "Age structure is the biggest driver of the age-structure
effect" is close to tautological, and a referee can say so. It is a supporting result, not a
headline.

**1. Infections rise a little per person; deaths rise a lot.** Infections rise 1.23x (1.20-1.25)
against population growth of 1.14x, so 1.08x per person (1.06-1.10), and R at the start
of the epidemic rises 0.4% (2.59 to 2.60). Deaths rise
1.64x (1.51-1.77), or 1.44x per person. Without vaccination, infections per person do not rise at all
(0.99), so the small rise appears only with the vaccine programme in place. The
Shapley split makes the contrast sharp: age structure is **8% of the extra infections and 71% of the
extra deaths**. That is not obvious in advance, since an older population could plausibly have
produced a smaller epidemic (older people mix less) or a larger one. Instead a similar-sized epidemic
per person lands on more fragile people. Build the abstract around this. *Corrected 2026-12-22: the
earlier 1.14x was population growth, not infections. Do not write that the epidemic "barely
changes" or that infections grow only with the population. Corrected 2026-12-24: R was given as 0.77%,
which came from the South West test configuration; 0.4% is England, 07 run `20261222-121449-d8ce88fe`.*

**2. Vaccinating the old first does not rescue you.** The ageing effect is 1.64 with vaccination and
1.57 without; the vaccine supply-and-timing term is 1% of the excess deaths. The intuitive response
to an ageing population is to prioritise the elderly - that is already the policy, and the gap
survives it. This is also where the first submission was wrong in an informative way: it attributed
the effect to vaccine allocation dilution, which implied a fixable problem. It is not fixable that
way. Present that as a finding, not as an erratum.

**3. More vaccine helps, and a steady increase gets most of the benefit, but most of the extra deaths
remain (D-012 amendment 2, Fig. 4).** With the 2020-22 doses given oldest first, the 2047 population has
119k more deaths than 2020. Growing doses with total population (+14%) cuts that to 99k. A steady 20%
increase cuts it to 89k, and following each age group's growth, which needs up to 65% more doses at the
start, to 86k. So about three-quarters of the extra deaths remain, while the extra infections fall by
almost 90% (19.9M to 2.5-2.6M). Even when everyone willing is reached, two-thirds of the extra deaths
remain (C9, SI only). *Settled 2026-12-24.*

Supporting point: **who goes first matters most when doses are short.** Vaccinating ages 15-49 ahead of
50-69s costs 28.1k deaths with the 2020-22 doses, 9.5k at +14% and 4-6k at +20%.

The earlier version, "scale procurement to the age distribution, not the headcount", is withdrawn.
No scenario tested it. It rested on -12.1k admissions in 2020 against +48.0k in 2047, but the first
changes allocation only and the second changes supply and allocation together.

**4. The burden accrues while restrictions are at their tightest.** 82% of the excess deaths land
before Delta, with all three lockdowns in force, so this is not burden a better response would have
mopped up. An older England absorbs it as illness or averts it with more restriction than 2020 used.
Peak bed demand 1.42x, ICU 1.33x.

**5. It is not only a COVID story.** Deaths rise 55-64% under every pathogen profile, and for deaths no
profile is distinguishable from COVID. The absolute excess varies 12-fold (8.0k to 99.2k).
Admissions are where the profile matters: the ageing ratio is 1.47 for COVID, but 1.39 when older
adults are largely immune (E2) and 1.37 with an influenza-like severity gradient (E3). *Corrected
2026-12-22 for the E2 and E3 re-runs: "the only thing that dampens the effect is prior immunity in
older adults" is withdrawn, because E3 lowers admissions as much as E2.*

**The burden is already growing by 2027 (checked 2026-12-24).** Against the 2020 population under the same
rule, total deaths are 1.13x (1.04-1.22) in 2027 and 1.37x (1.26-1.47) in 2037, against 1.64x in 2047.
Per person, deaths are 1.08x (0.995-1.165) in 2027 and 1.24x (1.15-1.34) in 2037. So write that the burden is already
rising by 2027 and grows steadily, but not that ageing alone clearly explains the 2027 rise: the
per-person interval just includes no change.

---

## Traps: statements that would be wrong as usually phrased

**Contact data: intensity and structure must be stated together (D-008).** Reconnect participants
aged 70-74 report 4.82 contacts a day against POLYMOD's 7.82. Older people report *fewer* contacts
now. The normalised matrix nevertheless puts 70-74 at 1.25x POLYMOD, because overall intensity
fell about 22% and, within that smaller total, older adults hold a larger share than POLYMOD's
extrapolation assumed. Writing only "contemporary data show higher contact among older adults"
contradicts the raw data and Referee 1's own premise in R1.8, and reads as spin. Always give both
facts in the same breath.

**The contact-data range is a main result, not a caveat (D-008 amendment 3).** At production scale,
ageing raises deaths by 64% under POLYMOD (excess 99,200) and 41% under Reconnect C (64,200), with
treatment A at 57% (99,000) and not distinguishable from POLYMOD. POLYMOD stays the primary estimate
because beta(t) was fitted with its contacts and it is the only arm reproducing the observed time
course, but the 41-64% range goes in the abstract and gets its own figure. Reconnect does not
amplify anything, and no sentence may say it does. Frame it as a finding: POLYMOD's copied-down 70+
rate overstates how much infection reaches the oldest in an older population, and the size of that
overstatement is itself the answer to R1.7 and R3.3. Do not reuse D-008 decision 2's "only
strengthens the result" phrasing, and do not call D1 a mild sensitivity; both were written against
withdrawn figures.

**Give the ratio and the excess together, every time (D-008 amendment 3).** The POLYMOD-to-Reconnect
shift reads as modest in ratios (x0.86) and as a third of the finding in excess deaths (99,200 to
64,200), because the paper's quantity is (ratio - 1). Both numbers appear wherever the comparison
does. Choosing the metric that makes the inconvenient result look smaller is the specific failure to
avoid here.

**The D1 arm is not a "validated replay" (D-008 amendment 3, D-009).** The normalisation scalar holds
the model's R0 fixed, so the 2020 Reconnect run matches the period total for deaths (1.00) but not
the time course: pre-Delta 0.96, Delta 1.23, Omicron 1.12, peak ICU 0.74, admissions 1.06,
infections 1.08. A single scalar cannot match more than one quantity. Reserve "validated replay" for
the POLYMOD arm, describe D1 as R-matched, and give the by-period figures rather than the total
alone - a referee comparing replay panels will see the Delta and ICU gaps immediately. This is also
the main reason POLYMOD stays primary.

**The extrapolation artefact has a direction worth reporting as a finding (D-008 amendment 2).**
Under Reconnect C, infections per person in 2047 fall below their 2020 level at the top of the age range
(0.88 at 75-79, 0.84 at 80+) against POLYMOD's 1.04 and 1.05, while the effect on R is small in both
(-0.3% and +0.4%). *Corrected 2026-12-24 to the England production runs; the earlier 0.95, 0.88, 1.15, 1.19,
0.77% and 0.04% came from the South West test configuration.* Because Reconnect's per-capita contact drops steeply above 80, an ageing
population leaves the oldest a larger but still weakly connected group; POLYMOD's copied-down 70+
rate keeps them as connected as 70-74. So the artefact overstates how much infection reaches the
oldest in an older population. This answers R1.7 and R3.3 substantively rather than defensively.

**Disclose how the aggregate contacts were split (D-008 amendment 4).** The within-band age mix is
estimated conditional on participant age, in two groups: under 50 and 50 or over (commit 582a3f8).
A single global mix was built first and rejected, because it would have been estimated 65% from the
65+ contacts of participants aged 50 and over while being applied to aggregate contacts that are
74% from participants under 50 — and contact is age-assortative, so it over-allocated younger
participants' aggregate contacts to the oldest ages. Give the counts behind the two groups (1,519
and 2,819 individually reported contacts aged 65+) and name the global mix and the population-share
allocation as tested alternatives. Finer conditioning than two groups was rejected as too thin.

**E3 is not "influenza severity" (D-010).** E3's target curve is the UK influenza admission rate
per 100,000 *population*, which is attack rate multiplied by per-infection risk, so it carries
influenza's attack-rate gradient as well as its severity gradient. Describe E3 as an
influenza-like gradient in who becomes severely ill, state that the target curve embeds both
ingredients, and never write that E3 shows what an influenza-like pathogen would do.

**Module E scenarios are archetypes, not reconstructions (D-010 amendment 2).** They are inspired by
historic epidemics; none of them attempts to reproduce a specific pathogen, and the text must never
claim one does. This governs the whole module: E2 represents an epidemic in which older adults are
already largely immune, not the 2009 pandemic; E3 represents an influenza-like gradient of
hospitalisation burden, not influenza. It also licenses round numbers over false precision - E2's
susceptibility reduction applies from the 50-54 band with no weighting of the straddling band,
because the underlying estimate carries a credible interval of 0.02 to 0.92.

**E2 over-suppresses 45-64, and that is a limitation worth stating (D-010 amendment 2).** It gives a
relative attack rate of 0.22 there against England's 0.57 in 2009. Do not fix this by moving the
susceptibility boundary: attack rate is susceptibility times contacts, the model already has the
contacts, and England's drop at 65+ partly reflects that older people mix less. The honest reading
is that a susceptibility reduction measured within households does not transfer cleanly to
population-level mixing - a known caveat of household transmission studies.

**What Module E shows (07 run 20261222-121449-d8ce88fe; England, whole period, same-rule).** These
replace every earlier E2 and E3 figure.

| Profile | Admissions ratio | Deaths ratio | Excess deaths | Admissions vs COVID, paired | Deaths vs COVID, paired |
|---|---|---|---|---|---|
| COVID | 1.47 (1.41-1.54) | 1.64 (1.51-1.77) | 99.2k | - | - |
| E2, older adults largely immune (50+) | 1.39 (1.36-1.42) | 1.55 (1.47-1.64) | 8.0k | 0.94 (0.90-0.99) | 0.95 (0.86-1.04) |
| E3, influenza-like severity (deflated) | 1.37 (1.31-1.43) | 1.58 (1.46-1.71) | 69.0k | 0.93 (0.88-0.98) | 0.97 (0.88-1.06) |
| E3U, undeflated (sensitivity) | 1.33 (1.27-1.38) | 1.57 (1.44-1.70) | 56.5k | 0.90 (0.85-0.95) | 0.96 (0.87-1.05) |
| E4, children more susceptible only | 1.46 (1.40-1.52) | 1.62 (1.51-1.73) | 49.5k | 0.99 (0.93-1.05) | 0.99 (0.89-1.09) |

- **Say:** for admissions, both older-adult immunity (E2) and a less age-skewed severity gradient (E3)
  modestly reduce the ageing effect, by similar amounts (E2/E3 1.01, 0.97-1.06). Greater child
  susceptibility alone (E4) shows no detectable change.
- **Say for deaths:** the ageing effect is similar under every profile. Every interval against COVID
  includes 1.
- **Do not say** that only prior immunity dampens the effect, that severity moves it and
  susceptibility does not, or the reverse. All three framings are withdrawn.
- **Do not lean on E2 against E4.** For admissions it is borderline, 0.952 (0.908-0.998); for deaths
  it is 0.96 (0.88-1.05).
- **"Dampens" is about cumulative admissions, not peaks.** E2's peak general-bed ratio is 1.68
  (1.47-1.94) against COVID's 1.42 (1.14-1.76), although the paired comparison includes 1 (1.20,
  0.92-1.54).
- Static standardisation accounts for the deaths excess under every profile: the dynamic share of
  deaths is 7% for COVID, 12% for E2 and 9% for E3, all with intervals including 0. For admissions it
  is 23%, 57% and 33%.
- E2's boundary does not matter: 50+ against the earlier 55+ is 1.01 (0.98-1.04) for admissions.

**E3 always means the deflated curve; the undeflated one is E3U (D-010 amendments 3 and 4).** Lead
with E3 and give E3U as the sensitivity. Any older note or log entry quoting E3 at 1.33 / 1.57, a
56.5k excess or 0.90 against COVID is E3U.

**For E3's deaths, report the ratio, never the "percentage of the gap surviving" (D-010 amendment
4).** Across the 65+ deflator bracket that percentage runs 43% to 95%, which looks alarming and is
an artefact: on the A1-referenced desk calculation COVID's deaths ageing ratio is 1.60 and E3U's is
1.53, so the gap being
shared out is 0.07, and a share of a small number is unstable by construction. The underlying
quantity barely moves - E3's deflated deaths ratio spans about 1.533 to 1.570 across the same
bracket. Give the ratio and its interval. The gap-share framing is fine for admissions, where the
gap (1.44 against 1.28) is large relative to the ratios.

**E3's source outcome is not the model's outcome (D-010 amendment 4).** Matias measures respiratory
disease broadly defined - ICD-10 J codes plus cough, abnormalities of breathing, non-specific viral
infections and sepsis - not hospitalisation for influenza, while the model's admission probability
is fitted to COVID admissions. Disclose it as a mismatch of outcome definition, distinct from the
attack-rate conflation that deflation fixes. The archetype framing carries it, but a referee who
reads Matias will notice if we do not say it first.

**E3's severity is flat above 75: disclose it, but it is not the driver (D-010 amendment).** Matias'
top band is 75+, so E3 gives 75-79 and 80+ the same admissions per infection where COVID gives a
two-fold step. Disclose that, because a paper arguing that coarse top age bands create artefacts
should not leave one unmentioned. But it does not drive the result (desk check on E3U): un-flattening the top band moves
the admissions ageing ratio from 1.279 to 1.293 against COVID's 1.438, so 91% of the gap survives,
and 92% survives un-flattening every band. The gap comes from the between-band contrast, and from
the child end: 25% of 2020 admissions are in the under-20s under E3 (35% under E3U) against COVID's
4.5%.

**Influenza's real mortality gradient is more old-skewed than E3 can represent (D-010).** The
published admission and death curves cannot both be imposed: doing so requires a death-given-severe
multiplier of 2.75 at 80+, which puts p_G_D at 1.92. State this as a structural limitation of the
model, not a modelling preference, and note that the omission runs against us — true influenza
mortality would push the ageing effect up, not down. Do not write that influenza-like profiles
reduce the ageing effect on deaths; the earlier static figure of 1.78 used the unimplementable
death curve and is withdrawn.

**E2 and E4 are illustrative, not estimated (D-010).** The susceptibility values are Cauchemez's
point estimates from a US household study, 1.96 (95% CrI 1.05-3.78) for the young and 0.17
(0.02-0.92) for older adults, the second spanning almost no reduction to near-total. Give the
intervals. Note that infectivity did not vary with age in that study, which is why only
susceptibility is altered.

**Why E2 stopped being a severity scenario (D-010).** England's 2009 case-severity ratios were
themselves U-shaped, so a "2009-like severity curve" would have duplicated E3. What distinguished
2009 was who was infected: an infection attack rate of 29.5% in 5-14-year-olds against 0.8% in the
over-65s. Say this explicitly when introducing E2 — it is the justification for the scenario and
it pre-empts the obvious referee question about overlap with E3.

**Readers meet the scenarios before any definition of them.** Nature Health runs Results before
Methods, so a reader hits A1, B1, B3 and the A2 variants with no vocabulary for them. Introduce each
in plain words at first use in Results - "the 2020 population under the same allocation rule", not
"B1" - and keep the codes for the figures, their captions and the SI. This is the single likeliest
way for a correct analysis to read as impenetrable.

**The decomposition is reported as Shapley values, not a single ordering (D-011).** Say so plainly
in Results - "we report Shapley values" - with the definition in Methods and the per-ordering
numbers in the SI. A Shapley value is the average of a factor's marginal contribution across every
ordering of the factors, and it is the only attribution that is order-free, sums exactly to the
total, gives equal factors equal shares and gives nothing to a factor that contributes nothing. Do
not describe a single sequential chain as if its components were context-free effects. Two further
supports worth giving: Fig. 2D's static benchmark reaches about 92% of the deaths excess by a route
involving no ordering at all, and for deaths age structure beats size in every one of the six
orderings (Pr at least 0.98 in each). Do not extend that claim to admissions: there it is a tie
when age structure comes first (83.3k against 83.1k and 77.8k). The Shapley age value does exceed
size for admissions, by 44.8k (20.0-69.6k), so make the comparison on the Shapley values rather
than on every ordering.

**Say which way the ordering bias runs (D-011).** Worth one sentence in the SI, because it is a
point in our favour that a reader will otherwise suspect runs the other way: applying a factor last
applies it to the largest base, so the old chain, which applied the vaccine step last, gave
vaccination the most generous share it could have - and it still lost heavily to age structure.
Equally, the old chain applied size first, which gives size the second-smallest of the six values
(67.0k admissions; the smallest is 64.7k, from vaccine then size then age). So the chain understated
size and the published split must be the Shapley one rather than the flattering one - but do not
write that size-first is the minimum, because it is not.

**The vaccine component is an average of opposite effects, and must be labelled as such (D-011
amendment).** Its Shapley value is 16.7k admissions (12.7-20.9) and 0.8k deaths (-0.4 to 1.9), but
across the six orderings it runs from -14.4k to +48.0k admissions and -4.6k to +5.8k deaths, and by
period the deaths term is +1.7k pre-Delta, -2.3k Delta and +1.4k Omicron. The sign flip is a real
age-structure-by-vaccine interaction: the modelled vaccine package slightly reduces burden in a
2020-shaped population and increases it in a 2047-shaped one, because supply scaled to the total
does not give a much larger older population the coverage it had. Report the range beside the bar,
state the interaction as a finding - the adequacy of a vaccine programme degrades as the population
ages - and never let a near-zero bar read as "vaccination is irrelevant to ageing"; Fig. 3D shows it
matters during Delta.

**The "vaccine supply and timing" component bundles supply and allocation.** The step from
A2_scaled_by_age to A2_central changes the supply rule (scaled_by_age to scaled_total) *and* the
allocation rule (observed to the JCVI queue). It therefore cannot be described as the effect of
either one alone - C5 to C8 and Fig. 4 separate them (D-012). State what it does mean: A2_scaled_by_age is a
generous counterfactual that supplies whatever it takes to reproduce 2020's per-age coverage in a
much older population, so the component is the penalty for not being able to do that. Never call it
"the effect of vaccination".

**Never give a decomposition percentage without naming its denominator.** There are two, and they
differ. The three Shapley factors sum to A2_central - A1, the excess over the 2020 pandemic as it
actually happened: 209.1k admissions and 95.3k deaths. Fig. 2's headline excess is A2_central - B1,
against the 2020 population under the same allocation rule: 221.2k and 99.2k. The grey
allocation-rule bar is exactly the difference, 12.1k and 3.9k.

Use A1 as the denominator for the decomposition shares, so they sum to 100% and answer a clean
question - compared with the pandemic as it actually occurred, how much of the extra burden is
attributable to each factor. Do not use the B1-anchored total for shares: it includes a difference
between two 2020 scenarios, which is a model-fidelity gap rather than burden in 2047. Keep B1 as the
headline reference for the excess itself (D-004).

The obligation that follows: give both anchors together, once, early, with the grey bar named as the
bridge. For example - a 2047 pandemic causes 99,200 more deaths than the same population would under
the same allocation rule in 2020, and 95,300 more than the 2020 pandemic as it actually occurred;
the decomposition below is of the latter. Also keep the existing rule from README_07_contrasts.md:
use ratio_of_means for shares where the excess is small, since the per-draw share is unstable there.

**The modelled queue matches the real rollout overall but not by period.** B1 against A1 is about
-2.5% of admissions over the whole period, which supports describing the JCVI queue as a close
approximation to what happened. By period it is -18.9% for Delta admissions and -23.3% for Delta
deaths. So any sentence claiming the modelled allocation reproduces the observed rollout must be
scoped to cumulative totals; it is wrong for the by-period results, which is exactly where Fig. 3
panel B lives. The likely reason is that an idealised strict-priority queue and the real programme
agree at the start and the end of the campaign and diverge in the middle, where overlapping cohorts,
at-risk groups vaccinated alongside age bands, and regional variation all pull against strict order.

**`scaled_by_age` supply means two different things, depending on the allocation (D-012).** With
`observed` allocation (A2_scaled_by_age) it keeps the 2021 age pattern. With a queue (C5, C6) the day's
doses are pooled across ages first, so only the size and timing of the supply are kept and the queue
decides who gets them. Say which is meant every time. The scenario grid is not a full
supply-by-allocation factorial: 14 of its 18 cells are legal.

**Growing doses with each age group is not "doubling" them (D-012).** The 80+ group grows by 86%, but
many early doses went to other groups. The extra is about 65% in late December 2020, 50% in
mid-January and 44% in total by 31 January 2021, and 20% over the whole programme.

**Say a steady increase gets "most of" the benefit, never "all" or "the same" (D-012 amendment 2).** With the
same 20% more doses, following each age group averts 2.9k more deaths (0.8k-5.2k) than a steady
increase. That is small beside the 10.3k (8.0k-12.6k) from having the extra doses at all, but it is not
zero. For admissions the difference is not clear (5.1k, -2.1k to 12.1k). "Beyond population growth gains
little" is wrong for both outcomes.

**The "+20%, steady" line in Fig. 4A steps up slightly in autumn 2021; explain it if asked (D-012 amendment
2).** C7 is built to supply the same totals as C5, matched separately for first and second doses (+19.5%)
and for boosters (+22.9%), which gives +20.4% overall. The booster figure is higher because, up to
February 2022, boosters went mostly to older people, whose age groups grow most by 2047. The line
therefore sits at about 19.5% until mid-September 2021, rises to about 22.5% when most doses are
boosters, then drifts back to about 21%. The cause is the two different multipliers, not the fact that
boosters are scaled separately: one multiplier applied to both would give a flat line. Put this in the
SI vaccine methods. For the caption, if wanted: "The steady 20% increase is slightly larger for boosters
(23%) than for first and second doses (19.5%), to match the totals of the programme that follows each
age group."

**Figs 3 and 4 do not contradict each other on vaccines; say why (checked 2026-12-24).** Fig. 3 gives vaccination about 1% of
the extra deaths, while Fig. 4 shows 20% more doses averting 10-13k. They answer different questions.
Fig. 3 compares the central programme (+14%, oldest first) with one that keeps 2021's coverage in every
age group (A2_scaled_by_age), averaged over orderings. Fig. 4 compares amounts of vaccine, always
oldest first. That queue is more efficient than the real 2021 pattern: with the same +20% doses it
gives 241k deaths (C5) against 249k (A2_scaled_by_age). One sentence in the Results is enough.

**The bed-peak comparison is like for like (checked 2026-12-24).** General and ICU beds peak before Delta in both B1
and A2_central, so the peak ratios compare the same wave.

**Overlapping intervals in Fig. 4C do not mean the programmes are equal (D-012 amendment 2).** Each interval
compares one programme with 2020. Differences between programmes are paired and much tighter; quote
those in the text.

**The infections in Fig. 4C are totals, not per person (D-012 amendment 2).** The 2047 population is 14%
larger, so "extra infections almost disappear" means the total count. Say so.

**"Under-50s first" needs its definition beside it (D-012 amendment).** Both orders start with health
workers, 70+ and the clinically vulnerable. The difference is ages 15-49 ahead of 50-69s, with ages
5-14 vaccinated identically under both. Do not write "18-49", "younger people first" or "children
first". Current costs are in D-012 amendment 2. Do not quote 29.8k, 5.9k or 2.6k deaths, which come from
earlier runs that also moved children ahead of 50-69s.

**C9 and C10 are SI only; describe them by doses given (about +23%), never "+48%" (D-012 amendments).** Say that they show
where extra doses stop being used, not the most that vaccination could achieve.

**Explain age-scaled supply by what it buys (D-012 amendment).** In 2021, 55% of 70-79s had a first dose by
31 January. In 2047 that takes doses grown with each age group (57%); doses grown with total
population reach 19%, and the 2020-22 doses 4%. This is scheduled coverage under the oldest-first
queue.

**`A2_observed` is not a baseline for vaccine policy (D-012).** It repeats 2021's doses age group by
age group and leaves 80+ first-dose coverage at 51%. Use C1, the same doses re-allocated oldest first.

**Panel A and panel D of Fig. 2 use different comparators, and the text must say so.** Panel A
compares against population *growth* (1.14). Panel D compares against growth *plus* the change in
age structure, holding each age group's 2020 per-person rates fixed. Both are true and they answer
different questions, but a reader who has just absorbed "far beyond population growth" will read
panel D as a contradiction unless the distinction is explicit in the caption and again in Results.
This is the likeliest route to a referee writing "the authors' headline overstates their own panel
D".

**The static benchmark explains deaths but not admissions (Fig. 2D).** Admissions: simulated
221,188 (195,938-247,189) against a static expectation of 170,271 (163,107-178,568), so the
simulation exceeds it by 30% with non-overlapping intervals. Deaths: simulated 99,158
(83,629-115,702) against 91,744 (84,795-98,857), a ratio of 1.08 with heavily overlapping intervals.
So deaths rising 1.64x against 1.14x growth is a large real effect that is almost entirely explained
by who the population is, while admissions are where the dynamics add something. Report the
asymmetry as a finding rather than letting it read as an inconsistency. Note also that this reading
is contact-data dependent: static standardisation predicting the whole excess for deaths holds under
POLYMOD, and under Reconnect C it over-predicts (58% against 41% simulated).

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

**The vaccine queue reaches children earlier than the real rollout did (D-012 amendment).** The last
priority group is ages 5-29 together, with no later start for under-18s. In the real data, first doses
at 10-14 reached 1% of willing people on 2 September 2021; the queue does so on 19 June in B1 and 30 June in A2_central, giving
about 974,000 and 539,000 first doses at 10-14 before the real start. State this in the SI for every
queue scenario. The headline compares two scenarios that follow the same rule, but they reach children at different
rates, and we ran no sensitivity test: do not claim the effect is negligible.

**The under-50s-first order also applies to boosters (D-012 amendment).** Only 27% of 50-54s are boosted in
C3 against 81% in A2_central, so part of that order's cost may come from boosters during
Omicron, not only from first and second doses. Say so wherever its cost is reported.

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

**Within-band allocation of the aggregate contacts (D-008 amendment).** 57% of Reconnect's
contacts carry only a broad band (0-17, 18-64, 65-91) and must be placed. We place them by the
observed age mix of the exact-age contacts in the band. State this, and state that the alternative
of placing them by population share was tested and rejected because it forces per-capita contact to
be flat across 65-91 by construction, which is the POLYMOD artefact the scenario exists to remove.
Both allocations lie inside the range spanned by the treatment-A sensitivity (80+ at 1.09 and 1.17
against A's 1.48); say so, because it is a stronger answer to R1.7 than either number alone.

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
- Reprojecting the contact matrix onto a changed population moves individual cells by about 35%
  but its dominant eigenvalue by only 0.75%. Useful for explaining why demographic change alters
  who is infected far more than it alters overall transmissibility. (D-009)
- Per-capita contact relative to POLYMOD under the model-R normalisation now in the code: 1.274 at
  70-74, 1.336 at 75-79, 1.130 at 80+. The figures 1.25 / 1.31 / 1.09 in the first D-008 amendment
  were computed under the superseded contact-eigenvalue normalisation; the argument there is
  unchanged but do not quote those three numbers. (D-009)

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

---

## Figures: to build after the production runs

Thom is doing all figure work once the runs are finished (2026-12-18). Nothing here is urgent; it
is here so none of it has to be reconstructed later.

**The revision uses a new five-figure set**, specified in the plan's Figures section. Only Fig. 1
reuses a submitted figure; the submitted Figs 2-3 are demoted to Extended Data.

| | Message | Scenarios |
|---|---|---|
| Fig. 1 | Motivating the problem: England is ageing fast, and severe-disease risk climbs steeply with age | - |
| Fig. 2 | Ageing raises severe burden far beyond population growth: totals, per capita, by age, all-setting deaths, peaks, against the static benchmark | A1-A3, B5 |
| Fig. 3 | What drives the excess: size, composition and vaccine supply/timing, by period | B3, B4, A2 |
| Fig. 4 | How vaccine supply must grow for the 2047 population: doses needed, infections against deaths under two priority orders, and the extra burden that remains (D-012 amendment 2) | C1-C3, C5-C8, A2_central, B1 |
| Fig. 5 | Robustness: deaths and admissions per person, and total deaths in 2020 and 2047, changing one assumption at a time (D-013) | A2_central, D1, D1A, E1-E4, A4 central, G1, G2 |
| Extended Data | Queue validation; C1-C4 factorial (0S8), coverage by age and peak beds, and a C9-C10 table (D-012); submitted Figs 2-3; contact matrices; profile curves; occupancy at historical intervention dates; migration grid; decomposition chain beside the full scenario grid | B1, A, C |

There is no Fig. 6 in the new set, and no planned figure draws on `1_month_earlier`.

**Fig. 1 is motivation only, not study design (decided 2026-12-18).** Four panels: A population by
age 2020 against 2047, B % change by age, C regional variation, and a new D giving hospitalisation
and death risk per infection by age, on a log scale, taken from the paper's own fitted 2020 severity
rather than an external citation. Place D directly beneath B so the two share an age axis: the
reader then sees that the population grows fastest exactly where the risk curve is steepest, and
does the multiplication unprompted. That is the figure's whole job.

- Panel D states the premise; it does not preview the result. Do not plot the *share* of
  hospitalisations or deaths by age instead - a share already contains the population age structure,
  so the 2047 version is partly arithmetic, and previewing the result is Fig. 2's job. If the
  visceral number is wanted, the caption can carry it ("X% of 2020 deaths were in the over-75s")
  without spending a panel.
- No vaccine panel. Vaccine allocation is no longer the headline mechanism (D-007), so opening with
  vaccine uptake would signal the story the revision overturned. Vaccination belongs to Fig. 4 and
  the Extended Data queue validation.
- Panel D also plants the parameter that Fig. 5's influenza rows vary, so E2-E4 have something to
  refer back to.
- If four panels crowd, C is the one to demote: regional variation is context, not part of the
  claim.

**The decomposition chain moves to the SI (decided 2026-12-18).** It is a methods schematic, not
motivation, and it belongs beside the full grid of new scenarios so a reader can see how all of them
relate to each other and to the chain. Keeping it out of the main figures leaves Fig. 1 doing one
job and Fig. 3 carrying the decomposition results.

**Fig. 2 as drafted (run 20261218-174215-8e8298c2), points the caption must carry.** The figure is
good as it stands and is not being changed; these are write-up obligations rather than fixes.

- Every panel references **B1**, the 2020 population under the same allocation rule, not A1. The A1
  comparison (admissions +43.6%, deaths +59.9%) sits in the caption. Never quote a ratio without
  naming which reference it uses.
- Values are cumulative to 24 February 2022.
- Panel C shows each scenario's own peak over the whole period. Nothing constrains the 2020 and 2047
  peaks to fall in the same wave, so the caption must say so; "peak beds" otherwise invites a
  like-for-like reading. Check which wave each falls in and say if they differ.
- Panel A carries three outcomes (admissions, hospital deaths, all deaths); panels B, D and E carry
  two. Worth one clause so the reader does not go looking for the third.
- Panel B stays on a linear axis. A log scale is not available, not merely undesirable: 5-9
  admissions is -165 (-318 to -11), 5-9 deaths -3.2, 10-14 deaths +2.2 with an interval crossing
  zero, and 70-74 deaths runs -178 to +2,734. The white space is also the message.
- The negative 5-9 bar deserves a sentence: fewer admissions in that group in 2047 because the child
  cohorts shrink. A concrete illustration that this is redistribution, not uniform growth.
- Panel C is the only panel where colour encodes population year rather than outcome. Defensible,
  since it encodes something different, but make it a deliberate choice rather than an inheritance
  from Fig. 1.
- `population_year` for B1 is 2019 in the registry while the figure's axis says 2020 (errors row
  10). The vintage question now shows on an axis, not just in a caption.

**Fig. 3 Shapley values, England, whole period, as a share of A2_central - A1** (production runs
2026-12-20; recheck against 07 before quoting, these were computed in scratch from the 06 files):

| Factor | Admissions | All deaths | Infections |
|---|---|---|---|
| Population size | 73.8k (56.1-92.0), 35% | 26.5k (15.4-37.6), 28% | 5.32M (4.84-5.81), 69% |
| Age structure | 118.6k (101.6-136.8), 57% | 68.0k (57.9-78.8), 71% | 0.59M (0.13-1.06), 8% |
| Vaccine supply and timing | 16.7k (12.7-20.9), 8% | 0.8k (-0.4 to 1.9), 1% | 1.80M (1.50-2.13), 23% |
| Total | 209.1k | 95.2k | 7.72M |

**Fig. 3 as drafted (run 20261218-191056-53e057d3).** Panels keep their current form. Outstanding
work and write-up obligations:

- **Infections are a third outcome in panel A, and the split is not what was predicted.** The
  prediction was "almost entirely population size with very little age structure". Age structure is
  indeed small at 0.59M (8%), but size is 5.32M (69%) and **vaccine supply and timing is 1.80M
  (23%)**, not negligible. The contrast with deaths is still the paper's mechanism in one line, and
  it is sharper than predicted: infections are driven by how many people there are and by the
  vaccine programme, and barely by age structure, while deaths are driven overwhelmingly by age
  structure (68.0k, 71%). The epidemic is much the same; the population it meets is more fragile.
- **Nothing else in Fig. 3 is about transmission.** All four panels are burden. Ageing raises R by
  0.4% under POLYMOD and 80+ infections per person by only 1.05, so the honest message is that
  ageing changes consequences far more than it changes spread.
- **Panel A shows Shapley values over all three factors (D-011).** Three new corner scenarios are
  needed: age structure alone (2047 age structure at 2020 total size, scaled_by_age, observed);
  size + vaccine (B3's population, scaled_total, jcvi); and age + vaccine (the age-structure-alone
  population, scaled_total, jcvi). With A1, B3, B1, A2_scaled_by_age and A2_central that completes
  the eight corners. The grey allocation-rule bar is not a factor and stays outside the calculation.
  Keep the sequential chain and the per-ordering numbers in the SI.
- **Keep the allocation-rule bar separate, in grey.** It is the difference between two 2020
  scenarios, not a driver of the 2047 excess - it closes the gap between where the chain starts (A1,
  the rollout as it happened) and the reference the headline uses (B1). Merging it into the vaccine
  component would mix a 2047 effect with a 2020 model-fidelity gap. That it is the largest admissions
  bar in Delta and turns negative in Omicron is information the reader is entitled to.
- **Panel C: facet by age band (0-74, 75+) with free y.** Per-capita scaling was considered and
  rejected: 80+ holds roughly 5.3 million people in 2047 against roughly 3.9 million in a five-year
  band, so it only shrinks the dominance from about 15:1 to about 11:1. A log axis and 100% stacking
  are both unavailable because components go negative at 70-74. Panel C earns its place mainly on
  the vaccine component appearing in people's 20s, which is not visible in Fig. 2B.
- **Panel D is a robustness claim, not a vaccination effect.** It compares two ratios, with
  vaccination removed from *both* arms. Deaths rise 1.64x with vaccination and 1.57x without, so the
  ageing effect is not created by the vaccination programme - the strongest available answer to the
  reading that this is a vaccine-scheduling story. The exception is Delta, where the ratio is 1.19x
  larger with vaccination (1.11-1.27); say so explicitly rather than leaving it to be spotted. The
  no-vaccination runs hold transmission rates fixed, so they are a diagnostic, not a counterfactual
  history.
- **B3 scales to 2047 *regional* totals**, so the population-size component quietly includes
  between-region redistribution as well as national growth. One clause in the caption.
- A1's registry note still reads "labelled 2019 in code, Errors row 10", so the population vintage
  question now sits inside the decomposition's starting scenario.

**The corner lattice belongs in the SI too (D-011).** Eight scenarios arranged by how many factors
are switched on, twelve edges each coloured by the factor it turns on, with the caption making the
two points that do the explanatory work: every left-to-right path is one ordering, and twelve edges
reuse only eight model runs. It is the cheapest way to make a Shapley decomposition legible to a
reader who has never met one.

**The scenario chain diagram belongs in the SI** (decided 2026-12-18), as a vertical schematic:
B1 to A1 to B3 to A2_scaled_by_age to A2_central, each arrow labelled with what changes and what it
contributes, closing on the statement that the four differences sum exactly to the Fig. 2 excess.
Also worth considering as a strip above Fig. 3 panel A, since panel A currently asks readers to
accept a composition whose construction is invisible - it may do more good there than panel C does.

**Keep the migration finding from the submission: migration changes the population a lot and the burden
little (Thom, 2026-12-24).** Make it explicitly in the Results beside Fig. 5. All three projections use the
central vaccine rule (England, 2047, 07 run `20261222-230538-b94ef996`):

| Migration | Population | Aged 65+ | Aged 80+ | Admissions | Deaths | Deaths per person v. 2020 |
|---|---|---|---|---|---|---|
| Low | 60.2M (+6%) | 14.6M | 5.30M | 672k | 250k | 1.51 (1.41-1.63) |
| Principal | 64.4M (+14%) | 14.7M | 5.33M | 689k | 255k | 1.44 (1.33-1.56) |
| High | 69.8M (+23%) | 14.9M | 5.36M | 715k | 260k | 1.36 (1.25-1.46) |

- **The point:** from low to high migration England has 9.5 million more people (+16%), but only 3.7% more
  deaths and 6.5% more admissions.
- **Why:** migration mostly adds younger people. 85% of the extra people are under 50 and 3.5% are 65 or
  over, so the number of older people, who carry most of the severe burden, barely changes.
- **Per person, burden falls as migration rises**, because the same number of older people is spread over a larger
  population. That is a change in the denominator, not protection: do not write that migration reduces
  pandemic deaths.
- **Correct the old wording.** The submission says migration leaves the age composition "largely intact".
  The number of older people is nearly the same, but their share is not: 65+ falls from 24.2% to 21.4%.
- Daily vaccine doses grow with total population, so the high projection also has more doses. The
  comparison is therefore migration with supply keeping pace; say so (R1.21).
- **Do not keep** the old heading and claim that vaccine strategy rather than migration sets the scale of
  the risk. Its "historic vaccinations" arm is `A2_observed`, which is no longer used (D-012).

**Fig. 5, robustness (D-013).** Design, rows and numbers are in D-013. For the text:

- **Say:** deaths and admissions per person are higher in 2047 under each alternative assumption, changed
  one at a time. Deaths per person rise by 24% to 63%, against 44% in the main estimate.
- **Never say** "under every assumption", "in all scenarios" or anything that implies combinations. State
  plainly that combinations were not tested.
- **Own the contact result.** Using all contacts from the 2024-25 survey cuts the rise in deaths per person
  from 44% to 24%, and the extra deaths from 99k to 64k. Give both numbers (D-008, metric discipline).
- Link the two scales once: 1.44 per person is the headline 1.64 in total deaths, in a population 14%
  larger.
- The contact and pathogen rows change both years. The 80+ and future population rows change 2047 only
  and use the standard 2020 run.
- All rows keep the fitted transmission over time and the historical restriction dates.
- The pathogen rows are illustrative archetypes, not reconstructions (D-010 amendment 2).
- "Children more, adults 50+ less susceptible" has few extra deaths (8k) because that epidemic is much
  smaller in both years (14k deaths in 2020), not because ageing matters less.
- The dynamic share for every row, and E3U, go in an SI table.

**Contact matrices, Extended Data (D-008).** The plan already allocates Extended Data panels for
the contact matrices and the profile curves, so E3's realised severity curve belongs there too -
including its flat 75+ band (D-010 finding b), which must be visible rather than described. R1.7
asks to see the matrix, so this is a referee deliverable rather than a nicety. Plot per-capita contact rates against POLYMOD's, and include
POLYMOD's identical 15.909 at 70-74, 75-79 and 80+ — that flat run is the artefact the whole
scenario exists to correct, and showing it is more persuasive than describing it.

**Figure file names do not match figure numbers in the submitted manuscript.** Checked against the
submission: `Figures/Fig4.png` is manuscript Fig. 2, `Figures/Fig2.png` is Fig. 5, and
`Fig4_3row.png` is Fig. 4. `Fig3_old.png` and `FigS5.png` are unused. Rename on the way through, or
at minimum do not assume the number in a file name is the number in the paper.

**The broken `Fig3` and `Fig6` orderly tasks are superseded, not to be repaired.** Both query the
retired `vaccine_assumptions` parameter, and `Fig6` also carries 18 dependencies on
`1_month_earlier`, a rule dropped when `vaccine_assumptions` was split, so no run can satisfy them.
Do not reinstate that rule: no figure in the new set draws on it, and reinstating it would mean a
new scenario arm across all regions for a counterfactual with no request ID in the plan. Note that
the old task names never matched the submitted figure numbers anyway (`Fig4_Health_Outcomes` was
manuscript Fig. 2, `Fig5_Transmission_Differences` was Fig. 3), so the whole task-to-figure mapping
is being rebuilt. Retire the old tasks with the figures they fed rather than fixing their configs.
