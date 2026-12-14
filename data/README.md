# Scenario and reference data

`scenarios.csv`: six dose–response scenarios from Qiu et al. (2023), Tables 1–2, one row per dose. `true_obd=0` denotes the null scenario.

`published_table2.csv`: reported Table 2 selection and allocation percentages, mean sample size, and duration in months for TITE-mISO (original paper label mISO-B) and mISO-S, based on 10,000 trials per scenario. The values are historical reference data; rounded rows may not sum to exactly 100. The website's `assets/scenarios.js` contains a static representation of these data. Do not overwrite these files with newly simulated values.

Source: [Qiu et al., 2023](https://doi.org/10.1016/j.cct.2023.107139), Table 2; [author manuscript](https://pmc.ncbi.nlm.nih.gov/articles/PMC10065963/). Table 2 is on pages 20–21 of the [institutional repository manuscript](https://scholarworks.indianapolis.iu.edu/bitstreams/62d31bfc-5c41-445f-ae64-062cf45a53b0/download). No patient-level data are included.
