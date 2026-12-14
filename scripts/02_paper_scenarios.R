# All six scenarios. New simulations, not exact historical reproduction.
source("scripts/00_helpers.R")
B <- get_ntrial(10000)
results <- lapply(seq_len(6),function(id) {
  message("Running scenario ",id," (",B," trials, ",get_maturity()," maturity)")
  run_scenario(id,B,seed=20230400L+id)
})
write_results(results,"paper_scenarios")
print(do.call(rbind,lapply(results,`[[`,"summary")))
