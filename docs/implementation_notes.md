# Implementation notes and corrections

## Provenance and naming

TITE-mISO is the same delayed-outcome methodology published as mISO-B in Qiu et al. (2023), DOI [10.1016/j.cct.2023.107139](https://doi.org/10.1016/j.cct.2023.107139). `R/TITE_mISO.oc.R` is the only implementation distributed here. The supplied code has been refactored and corrected rather than preserved as a legacy copy. No original code file is shipped.

## Corrections and explicit implementation choices

| Area | Supplied behavior | Corrected implementation |
|---|---|---|
| Effective sample size / indexing | Drops doses with zero endpoint-specific ESS and treats compressed indices as dose numbers. | Uses actual consecutively tried doses for both endpoints; retains zero-ESS doses and handles zero-information PAVA groups. |
| Toxicity / futility closure | Removes interior gaps but can leave unsafe higher doses when the lowest dose fails, or futile lower doses when the highest dose fails. | Excludes first failing toxicity dose and all higher doses; excludes last failing efficacy dose and all lower doses. Uses strict `>` for posterior exclusion. |
| Fractional likelihood | Multiplies powers before taking logs. | Computes log kernel `y*log(p)+(n-y)*log(1-p)` directly, with zero exponents masked. ESS can be fractional, so ordinary `dbinom` is not appropriate. |
| Overdose allocation | Logical indexing flattens a dose-by-trial matrix and lacks percent scaling. | Sums dose-level mean within-trial allocation percentages at truly toxic doses. |
| Maturity rule | Counts resolved efficacy and toxicity separately, both strictly above 50%. Comment refers to both endpoints. | Default `joint` requires the same strict majority to have both endpoints resolved, consistent with the paper's wording and trial illustration; `marginal` retains separate strict majorities as sensitivity. This choice can affect duration and OBD selection and must be confirmed by the method authors. |
| Calendar / final analysis | Duplicate endpoint clocks, with a decision loop even at the last cohort. | Single calendar time; at maximum N wait for both windows then use final data to recommend an OBD, without making an unnecessary next-cohort assignment. |
| Timing of early stopping | Reports stopping decision time even if some endpoints remain unresolved. | Retains decision duration in `trial.dur`; also reports full scheduled follow-up duration in `trial.dur.followup`. Early-stop decisions remain absorbing. |
| Early-stop interpretation | No-selection percent labeled early stopping. | Retains `prob.stop` for no recommendation; adds `prob.early.stop` for stopping before maximum N. |
| Event generation | Draws unconditional times, with undefined parameters at probabilities 0 or 1. | Equivalent Bernoulli plus conditional inverse-CDF sampling for interior rates; zero-event rates supported; reject probability 1 for nonuniform families (finite two-point calibration cannot satisfy F(T)=1). |
| Dependencies / validation | Requires preloaded PAVA and lists unused package. | Explicit `Iso::pava()` and input validation. |

### Statistical conventions retained

The fitted efficacy likelihood includes all tried doses; candidate plateau starts are restricted to the admissible set. The AIC penalty is `2*l`, where `l` is the nominal number of groups before PAVA, rather than the number of distinct fitted blocks. First minimum wins ties. This follows the supplied function's convention; fitting only admissible observations is an alternative reading and should not be silently substituted. Exploration takes priority when the highest tried dose is safe and a higher dose exists; movement is one level at a time, including if delayed data reopen a previously tried dose. The supplied random arrival-opportunity polling mechanism is retained (when a maturity check fails, the next check occurs after another arrival gap). No additional stopping, backfilling, event dependence, or competing-risk model is introduced.

The simulator treats an event as resolved at its occurrence, and an event-free endpoint at the end of its window. Future events are generated only for simulation, never used in interim analysis before they occur. Both endpoint-specific fractional ESSs are recalculated at each decision. At the maximum sample size the two endpoints are fully observed. Early termination can occur before full follow-up; the final selection remains zero even if later outcomes would change admissibility.

### Paper settings and validation

The supplied function uses defaults muT=0.95, muE=0.8, and accrual=2. The article's Section 5 states 0.90/0.85 cutoffs and a delayed-outcome accrual of 3 per month, with 3-month windows, Weibull event times, and 50% of events in each half-window. Scripts explicitly use these paper-described settings rather than changing the original defaults. Whether the original Table 2 code used separate recalibration is not established by the available materials. Set alternative cutoffs explicitly for sensitivity analyses. The paper's published mISO-S results are historical comparison values; its implementation is not included.

Historical selection/allocation and duration values are transcribed from Table 2 (10,000 simulations). They are not newly generated or guaranteed to be reproduced. The joint maturity rule, threshold settings, monotone closure, and event-generation random-number ordering can change operating characteristics. Compare both maturity conventions and review the original calibration with the authors before formal release. No R runtime is available in the preparation environment; tests and simulations must be executed in R or GitHub Actions. The static site and links can be validated independently. This is simulation research software, not a clinical treatment decision system.
