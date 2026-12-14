# Example workflows

## 1. Scenario 2 from the paper

Prompt: “Run TITE-mISO with the Table 2 Scenario 2 rates and paper-described settings, 1,000 simulated trials, and report correct OBD selection, dose allocation, mean sample size and duration. State the maturity rule and Monte Carlo error.”

```bash
Rscript tests/smoke_test.R
TITE_MISO_NTRIAL=1000 Rscript scripts/01_single_scenario.R
```

The true OBD is dose 2. Report newly generated values from `outputs/tables/example_summary.csv` and `example_dose.csv`, not historical values as new results.

## 2. Maturity sensitivity

Prompt: “Compare joint and marginal strict-majority maturity rules under identical scenario settings. Report separately and explain why they can differ.”

```r
source("R/TITE_mISO.oc.R")
args <- list(ttox=c(.03,.1,.2,.3,.4,.5), teff=c(.4,.6,.6,.6,.6,.6),
             ntrial=1000, muT=.9, muE=.85, accrual=3)
set.seed(202304); a <- do.call(TITE_mISO.oc,c(args,list(maturity_rule="joint")))
set.seed(202304); b <- do.call(TITE_mISO.oc,c(args,list(maturity_rule="marginal")))
c(joint=a$trial.dur,marginal=b$trial.dur)
```

The two runs use the same starting seed, not necessarily paired patient-level random streams. A comparison is not a validation of either convention.

## 3. Null scenario and duration

Prompt: “Evaluate all six Table 2 scenarios, with special attention to Scenario 6. Distinguish no final OBD from early termination and decision duration from scheduled follow-up.”

```bash
TITE_MISO_NTRIAL=1000 Rscript scripts/02_paper_scenarios.R
Rscript scripts/03_plot_results.R
```

For Scenario 6, correct selection means no OBD. Do not treat an allocation to any dose as allocation to a true OBD.

## 4. Alternative time-to-event distributions

Use `dist1` and `dist2` 1/2/3 for uniform, Weibull and log-logistic, respectively; `dist3=2` for exponential gaps. Set `alpha1` and `alpha2` to 0.25 for late events with nonuniform families, and verify units for differing assessment windows. For the uniform family alpha is ignored. Record all settings and seed; never reuse published results as if they were generated under new settings.
