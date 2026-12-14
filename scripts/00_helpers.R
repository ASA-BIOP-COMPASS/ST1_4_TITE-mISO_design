# Run scripts from the repository root (RStudio or Rscript).
source("R/TITE_mISO.oc.R")
get_ntrial <- function(default) {
  value <- suppressWarnings(as.numeric(Sys.getenv("TITE_MISO_NTRIAL", as.character(default))))
  if (length(value)!=1L || !is.finite(value) || value<1 || value!=floor(value) || value>.Machine$integer.max)
    stop("TITE_MISO_NTRIAL must be a positive integer.")
  as.integer(value)
}
get_maturity <- function() match.arg(Sys.getenv("TITE_MISO_MATURITY","joint"), c("joint","marginal"))
scenario_data <- utils::read.csv("data/scenarios.csv")
reference_data <- utils::read.csv("data/published_table2.csv",check.names=FALSE)
paper_settings <- list(cohortsize=3,ncohort=20,phiT=.3,muT=.9,phiE=.5,muE=.85,
  alphaT=.5,betaT=.5,alphaE=.5,betaE=.5,dist1=2,dist2=2,dist3=1,
  alpha1=.5,alpha2=.5,maxt1=3,maxt2=3,accrual=3)
run_scenario <- function(id,B,seed,maturity=get_maturity()) {
  s <- scenario_data[scenario_data$scenario==id,]
  s <- s[order(s$dose),]
  if (!nrow(s)) stop("Unknown scenario.")
  set.seed(seed)
  oc <- do.call(TITE_mISO.oc,c(list(ttox=s$true_toxicity,teff=s$true_efficacy,
    ntrial=B,maturity_rule=maturity,return_trials=TRUE),paper_settings))
  ref <- reference_data[reference_data$scenario==id & reference_data$design=="TITE-mISO",]
  obd <- s$true_obd[1L]; sel <- c(oc$prob.stop,oc$prob.select)
  correct <- sel[obd+1L]; pub <- ref[[paste0("select_d",obd)]]
  trial <- oc$trials$summary
  dose <- data.frame(scenario=id,dose=c(0,s$dose),true_obd=obd,
    true_toxicity=c(NA,s$true_toxicity),true_efficacy=c(NA,s$true_efficacy),
    selection_pct=sel,allocation_pct=c(NA,oc$percent.pts),mean_patients=c(NA,oc$number.pts),
    published_selection_pct=as.numeric(unlist(ref[paste0("select_d",0:nrow(s))],use.names=FALSE)),
    published_allocation_pct=c(NA,as.numeric(unlist(ref[paste0("allocate_d",seq_len(nrow(s)))],use.names=FALSE))),
    ntrial=B,seed=seed,maturity_rule=maturity)
  summary <- data.frame(scenario=id,true_obd=obd,ntrial=B,seed=seed,maturity_rule=maturity,
    muT=paper_settings$muT,muE=paper_settings$muE,accrual=paper_settings$accrual,
    correct_pct=correct,correct_mcse_pct=100*sqrt((correct/100)*(1-correct/100)/B),
    published_correct_pct=pub,difference_correct_pct=correct-pub,
    no_obd_pct=oc$prob.stop,early_stop_pct=oc$prob.early.stop,
    allocation_at_obd_pct=if (obd==0L) NA_real_ else oc$percent.pts[obd],
    mean_n=oc$total.pts,published_mean_n=ref$mean_n,
    overdose_selection_pct=oc$prob.overd,mean_overdose_n=oc$num.overd,overdose_allocation_pct=oc$percent.overd,
    duration_months=oc$trial.dur,duration_mcse=if (B>1L) stats::sd(trial$duration)/sqrt(B) else NA_real_,
    full_followup_months=oc$trial.dur.followup,published_duration_months=ref$duration_months,
    difference_duration_months=oc$trial.dur-ref$duration_months)
  list(dose=dose,summary=summary)
}
write_results <- function(results,prefix) {
  dir.create("outputs/tables",recursive=TRUE,showWarnings=FALSE)
  utils::write.csv(do.call(rbind,lapply(results,`[[`,"dose")),file.path("outputs/tables",paste0(prefix,"_dose.csv")),row.names=FALSE)
  utils::write.csv(do.call(rbind,lapply(results,`[[`,"summary")),file.path("outputs/tables",paste0(prefix,"_summary.csv")),row.names=FALSE)
  writeLines(capture.output(utils::sessionInfo()),file.path("outputs/tables",paste0(prefix,"_session.txt")))
}
