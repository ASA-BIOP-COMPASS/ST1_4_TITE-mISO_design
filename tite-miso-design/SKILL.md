---
name: tite-miso-design
description: Plan, run, and interpret reproducible TITE-mISO (published as mISO-B) phase I/II dose-optimization simulations with delayed binary toxicity and efficacy outcomes.
---

# TITE-mISO research skill

Use this skill for hypothetical operating-characteristic simulations, not real patient dose assignment. TITE-mISO is the delayed-outcome methodology published as mISO-B in Qiu et al. (2023); preserve the publication citation and use TITE-mISO as the current design name. Do not conflate it with complete-outcome mISO or TITE-UNITED.

## Workflow

1. Read `reference.md`, `../README.md`, and `../docs/implementation_notes.md`.
2. Establish ordered toxicity/efficacy probability vectors, cohort size and maximum cohorts, number of trials, endpoint cutoffs and Beta priors, time windows, accrual, event-time distributions and half-window fractions. Clarify units and the maturity convention (`joint` default; `marginal` sensitivity). If the user requests the paper setting, use the explicit settings in `scripts/00_helpers.R`.
3. Validate inputs, use only `R/TITE_mISO.oc.R`, install Iso if necessary, set a seed, run `tests/smoke_test.R`, then run the specified simulation. Use an actual R runtime. If R cannot be executed, return reproducible commands and state that no new numerical results were generated.
4. Report selection by dose, no-OBD decisions, mean allocation and N, overdose, explicit early stopping, decision duration, and full scheduled follow-up duration. Percentages are 0–100; duration uses the declared time unit. Report seed, trial count, maturity convention, thresholds, Monte Carlo error and software versions.
5. For Table 2 comparison, read `data/scenarios.csv` and `data/published_table2.csv`. Historical results for TITE-mISO and mISO-S must be labeled published, not freshly simulated. The latter is a reference comparator, not implemented here. Explain any discrepancy and do not alter published values or claim exact reproduction.

## Guardrails

- Never invent patient outcomes, simulation results, or claims that tests passed.
- Never use fractional ESS as a literal binomial trial count in `dbinom`.
- Do not replace the AIC, maturity, monotone screening, exploration, or stopping rules without stating that a sensitivity/alternative is being evaluated.
- Do not infer endpoint dependence or censoring mechanisms from marginal rates.
- Do not use results to authorize treatment, live dose escalation, or substitute for protocol-level statistical and clinical review.

See `examples.md` for reproducible prompts and code. Cite Qiu et al., Contemporary Clinical Trials 2023;127:107139, DOI 10.1016/j.cct.2023.107139.
