# TITE-mISO: Time-to-Event Modified Isotonic Regression-Based Phase I/II Dose Optimization

[![Paper DOI](https://img.shields.io/badge/DOI-10.1016%2Fj.cct.2023.107139-176B87)](https://doi.org/10.1016/j.cct.2023.107139) [![R](https://img.shields.io/badge/language-R-276DC3)](https://www.r-project.org/) [![Website](https://img.shields.io/badge/project-website-176B87)](https://asa-biop-compass.github.io/ST1_4_TITE-mISO_design/)

**ASA-BIOP-COMPASS · ST1.4 · TITE-mISO design**

**Naming:** TITE-mISO is the time-to-event extension of mISO, originally published under the name **mISO-B** in Qiu et al. (2023). These names refer to the same underlying delayed-outcome methodology. TITE-mISO is the name used in this repository, including its sole simulator, `TITE_mISO.oc()`. The original publication title and citation are unchanged.

> Research-release draft. The simulator incorporates the corrections and explicit implementation choices in [implementation notes](docs/implementation_notes.md). R runtime validation and comparison with the paper are pending. This is not clinical decision software. Confirm release permissions and license.

## Scientific motivation

The optimal biological dose (OBD) may be below the maximum tolerated dose when efficacy plateaus. mISO combines binary toxicity and efficacy with order-constrained estimation. If outcomes require long assessment windows, waiting for every endpoint at each interim analysis can slow accrual. TITE-mISO uses partial follow-up information to support interim decisions while retaining the mISO safety and efficacy screening framework.

## What this project evaluates

- Endpoint-specific effective sample sizes: resolved outcomes have weight 1, unresolved outcomes contribute their observed follow-up fraction.
- Beta posterior tail probabilities for toxicity and futility, with monotone exclusion across tried doses.
- Weighted isotonic regression (PAVA) and candidate plateau AIC using a fractional binomial log kernel.
- Cohort-based exploration, one-level movements, and early termination, with a maturity-based suspension rule.
- Selection, allocation, no-OBD decisions, overdose measures, sample size and trial duration.

This repository simulates TITE-mISO only. Published mISO-S comparator results are included for context, not as a second simulator. See [ST1.3 mISO](https://github.com/ASA-BIOP-COMPASS/ST1_3_mISO_design) for the complete-outcome companion project.

## Repository structure

```text
.
├── README.md
├── DESCRIPTION
├── CITATION.cff
├── LICENSE
├── index.html
├── skills.html
├── assets/
├── R/
│   └── TITE_mISO.oc.R
├── scripts/
│   ├── 00_helpers.R
│   ├── 01_single_scenario.R
│   ├── 02_paper_scenarios.R
│   └── 03_plot_results.R
├── data/
│   ├── scenarios.csv
│   └── published_table2.csv
├── outputs/
│   ├── tables/
│   └── figures/
├── tests/
│   └── smoke_test.R
├── .github/workflows/r-check.yml
├── docs/
├── paper/
├── profile/
└── tite-miso-design/
    ├── SKILL.md
    ├── README.md
    ├── reference.md
    └── examples.md
```

## Agent skill and project website

The [agent skill](tite-miso-design/) documents inputs, algorithm, assumptions and reproducible analysis. It requires real R execution for new results. The [website](https://asa-biop-compass.github.io/ST1_4_TITE-mISO_design/) (after deployment) provides an interactive explorer for the six Table 2 scenarios, including published TITE-mISO and mISO-S trial durations. Open `index.html` locally without a server; enable GitHub Pages at Settings → Pages → main → /(root). See [Pages guide](docs/github_pages_website_guide.md).

## Requirements

R 4.0+ recommended; `Iso` for weighted PAVA. This is a source-based project, not an installable R package.

```r
install.packages("Iso")
source("R/TITE_mISO.oc.R")
set.seed(202304)
oc <- TITE_mISO.oc(
  ttox = c(.03,.10,.20,.30,.40,.50),
  teff = c(.40,.60,.60,.60,.60,.60),
  cohortsize = 3, ncohort = 20, ntrial = 100,
  phiT = .30, muT = .90, phiE = .50, muE = .85,
  dist1 = 2, dist2 = 2, dist3 = 1,
  alpha1 = .5, alpha2 = .5,
  maxt1 = 3, maxt2 = 3, accrual = 3
)
oc$prob.select
oc$prob.stop
oc$trial.dur
```

The example uses the paper's described simulation settings. The supplied function's defaults (`muT=.95`, `muE=.8`, `accrual=2`) are retained in the function for continuity, but the paper-scenario scripts explicitly set `.90`, `.85`, and 3 patients/month based on Sections 5 and the delayed-outcome setting. Original calibration files and seeds were not supplied, so exact Table 2 reproduction is not established.

### Run the simulations

From the repository root:

```bash
Rscript tests/smoke_test.R
TITE_MISO_NTRIAL=100 Rscript scripts/01_single_scenario.R
TITE_MISO_NTRIAL=100 Rscript scripts/02_paper_scenarios.R
Rscript scripts/03_plot_results.R
```

Remove the environment variable for the full run: `Rscript scripts/02_paper_scenarios.R` defaults to 10,000 trials per scenario. To examine sensitivity to the maturity convention, set `TITE_MISO_MATURITY=marginal`. In RStudio, `Sys.setenv(TITE_MISO_NTRIAL="100")` followed by `source("scripts/02_paper_scenarios.R")` works from the root; unset the variable for a full run.

| Script | Purpose |
|---|---|
| `01_single_scenario.R` | Scenario 2 example with outputs |
| `02_paper_scenarios.R` | All six Table 2 scenarios; new simulation results and reference differences |
| `03_plot_results.R` | New simulated selection and duration plots |
| `tests/smoke_test.R` | ESS, fractional likelihood, maturity, event-time, stopping and output tests |

Generated CSVs and figures are written under `outputs/`; the paper values in `data/` are never overwritten. The simulation reports Monte Carlo standard errors for correct decisions and duration. The included GitHub Actions workflow runs the tests and short example simulations on upload.

## Main inputs

| Argument | Meaning / default |
|---|---|
| `ttox`, `teff` | True binary toxicity and efficacy probabilities by ordered dose |
| `cohortsize`, `ncohort`, `ntrial` | 3, 20, 5,000 (function defaults) |
| `phiT`, `muT` | Toxicity ceiling 0.3; exclusion probability 0.95 |
| `phiE`, `muE` | Efficacy floor 0.5; exclusion probability 0.8 |
| `alphaT`, `betaT`, `alphaE`, `betaE` | Beta prior shapes, each 0.5 |
| `dist1`, `dist2` | Efficacy/toxicity event time: 1 uniform, 2 Weibull (default), 3 log-logistic |
| `dist3` | Interarrival gaps: 1 uniform (default), 2 exponential |
| `alpha1`, `alpha2` | Event fraction within half the window, default 0.5 (families 2/3 only) |
| `maxt1`, `maxt2` | Efficacy/toxicity windows, default 3 each |
| `accrual` | Expected arrivals per time unit without suspensions, default 2 |
| `maturity_rule` | `joint` (strict majority with both endpoints resolved) or `marginal` (separate strict majorities, sensitivity) |
| `return_trials` | FALSE; TRUE includes trial-level selection, allocation, durations and cohort decisions |

Time units must be consistent. Endpoints are simulated independently conditional on dose. For Weibull and log-logistic families, rates must be less than 1; a rate of 0 is supported, and the uniform family supports both 0 and 1. Uniform event times have half-window fraction 0.5 regardless of `alpha1`/`alpha2`.

## Output interpretation

| Field | Meaning |
|---|---|
| `prob.select` | Percent of all trials selecting each dose |
| `prob.stop` | Percent with no final OBD (includes no selection at maximum N) |
| `prob.early.stop` | Percent explicitly stopped before the cohort limit |
| `percent.pts`, `number.pts` | Mean within-trial allocation percentages; mean count by dose |
| `total.pts` | Mean total enrollment |
| `prob.overd`, `num.overd`, `percent.overd` | Selection percent, mean count, mean allocation percent at doses with true toxicity > `phiT` |
| `trial.dur` | Mean time to stopping/selection decision |
| `trial.dur.followup` | Mean time including full scheduled follow-up for all enrolled patients, even after early stopping |
| `true.toxicity.miso`, `true.efficacy.miso` | Input rates retained using original output-field names |

All percent fields use a 0–100 scale. `trial.dur` is in the same units as the windows and accrual rate; the paper scenario scripts use months. See [method reference](tite-miso-design/reference.md) for formulas.

## Published delayed-outcome results

Table 2 of Qiu et al. (2023) compares TITE-mISO (then named mISO-B) with mISO-S, which waits for complete outcomes at interim analyses. The following are **published reference values**, based on 10,000 trials per scenario, not results from the corrected simulator.

| Scenario | True OBD | Correct decision: TITE-mISO (%) | Correct decision: mISO-S (%) | TITE-mISO duration (months) | mISO-S duration (months) |
|---|---:|---:|---:|---:|---:|
| 1 | 1 | 83.9 | 82.1 | 42.5 | 76.2 |
| 2 | 2 | 52.8 | 54.7 | 39.5 | 70.5 |
| 3 | 3 | 51.8 | 54.6 | 38.3 | 67.8 |
| 4 | 4 | 49.8 | 51.5 | 36.7 | 63.6 |
| 5 | 5 | 62.1 | 63.2 | 38.7 | 67.8 |
| 6 | None | 100.0 | 100.0 | 15.8 | 18.3 |

The published comparison illustrates shorter trial duration with relatively modest differences in correct selection. For the null scenario, a correct decision is no OBD. Published values retain the paper's rounding. New results may differ because of the documented implementation corrections and calibration choices.

## Citation

Qiu Y, Zhao Y, Liu H, Cao S, Zhang C, Zang Y. Modified isotonic regression based phase I/II clinical trial design identifying optimal biological dose. *Contemporary Clinical Trials*. 2023;127:107139. [DOI](https://doi.org/10.1016/j.cct.2023.107139) · [Open full text](https://pmc.ncbi.nlm.nih.gov/articles/PMC10065963/) · [Publisher](https://www.sciencedirect.com/science/article/abs/pii/S1551714423000629) · [Citation file](CITATION.cff).

When citing TITE-mISO, use the publication above and identify it as the method originally called mISO-B. See [references](docs/references.md).

## License and validation

License pending owner approval (see [LICENSE](LICENSE)). This project is research code only. Check the [release checklist](docs/public_release_checklist.md) and verify numerical operating characteristics before relying on them.
