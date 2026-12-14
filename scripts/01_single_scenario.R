# Scenario 2, delayed-outcome setting described in Qiu et al. (2023).
source("scripts/00_helpers.R")
B <- get_ntrial(100)
result <- run_scenario(2L,B,seed=20230402L)
write_results(list(result),"example")
print(result$summary)
