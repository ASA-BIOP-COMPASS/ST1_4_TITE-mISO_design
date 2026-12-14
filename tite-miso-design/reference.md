# TITE-mISO methodological reference

TITE-mISO is the delayed-outcome extension of mISO published as mISO-B by Qiu et al. (2023). See Sections 2–5 of the [article](https://doi.org/10.1016/j.cct.2023.107139). This reference describes the implementation in `R/TITE_mISO.oc.R`; see [implementation notes](../docs/implementation_notes.md) for choices and corrections.

## Endpoints and effective sample size

Let j index ascending doses, k denote T (toxicity) or E (efficacy), U_k be the assessment window, and v_ik be observed follow-up truncated at U_k. An endpoint is resolved if the event has occurred or the event-free assessment window has ended. At a given calendar time use weight w_ik=1 if resolved, and w_ik=v_ik/U_k otherwise. Only events observed by that time are counted.

For dose j and endpoint k, n*_kj = sum(w_ik) and y_kj = number of observed events. The binomial approximation has kernel

`L(p_kj) ∝ p_kj^y_kj (1-p_kj)^(n*_kj-y_kj)`.

For a Beta(a_k,b_k) prior, the posterior is Beta(a_k+y_kj,b_k+n*_kj-y_kj). Toxicity and efficacy are modeled separately. The approximation is not an exact likelihood for arbitrary time-to-event distributions. Pending endpoint weights are fractional; do not pass fractional n to a binomial PMF.

## Screening

Exclude dose j and all higher tried doses if Pr(p_Tj > phiT | data) > muT. Exclude dose j and all lower tried doses if Pr(p_Ej < phiE | data) > muE. Intersect the two admissible sets. Equality at the cutoff is retained. Untried doses are not selected as final OBDs.

## Modified isotonic regression

For each candidate plateau start l, collapse efficacy observations at l through the highest tried dose. The grouped response proportions are y/n*, with n* as PAVA weights. Fit nondecreasing probabilities to the grouped observations, then expand the plateau back to the original doses. Compute the fractional log kernel on all tried doses with those fitted probabilities; omit zero-count terms. AIC(l)=2l−2 log L(l). The code uses the nominal group count l, compares candidate starts in the admissible set and selects the first minimum. Zero-information groups contribute no likelihood.

## Dose assignment and maturity

1. Begin with a cohort at dose 1. Generate independent binary endpoint statuses and times, with accrual gaps in a common unit.
2. At an arrival opportunity, update both endpoints for all enrolled patients. Suspend the next cohort until a strict majority at the current dose have resolved both endpoints (`joint` default); a separate-endpoint majority is available as sensitivity (`marginal`).
3. If the highest tried dose is toxicity-admissible and a higher dose remains, move up one level. Otherwise construct the overall admissible set and select the candidate OBD by AIC. If the set is empty, stop; else move one level toward the selected dose or stay.
4. At the cohort limit, observe all endpoints before selecting the final OBD. If an explicit stopping decision was made earlier, no dose is recommended.

## Event-time and arrival models

Uniform conditional event times on (0,U) have a half-window event fraction of 0.5. Weibull and log-logistic families are calibrated by F(U)=p and F(U/2)=alpha*p; their conditional event-time distribution is F(t)/p for t<=U. No-event patients are observed event-free at U. Rates 0 are supported; nonuniform rates 1 are rejected because the finite parameter calibration is undefined. For efficacy and toxicity the family, window and half-window fraction can be specified separately. Endpoints are generated independently given dose, with no competing event or informative dropout.

Interarrival gaps are Uniform(0,2/accrual) or Exponential(rate=accrual). The mean unsuspended gap is 1/accrual. Following a failed maturity check, reassess at the next random arrival opportunity; the next cohort begins when eligible. Decision duration and full scheduled follow-up duration are distinct.

## Parameter and result definitions

See the [README](../README.md) for defaults and all return fields. In particular `prob.stop` includes any no-OBD decision; `prob.early.stop` only counts explicit stopping before maximum N. `trial.dur` is the mean decision time and `trial.dur.followup` includes full scheduled follow-up. Allocation percentages are first calculated within each trial and then averaged; overdose allocation is their sum across truly excessive-toxicity doses. Rates are probabilities, but returned percentages are on a 0–100 scale.

## Limitations

The code is a research simulator and does not provide live trial-management decisions. There is no correlation model between endpoints, no competing-risks handling, no backfilling, and no calibrated optimal clinical setting for a specific trial. The maturity convention and cutoffs need review and calibration. Results from Table 2 are historical and must not be presented as output from this implementation until verified.
