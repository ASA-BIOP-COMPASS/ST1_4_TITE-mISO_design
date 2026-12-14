# Focused regression tests for the corrected implementation. Run from root.
source("R/TITE_mISO.oc.R")
if (!requireNamespace("Iso",quietly=TRUE)) stop("Install Iso first.")
near <- function(a,b,tol=1e-8) isTRUE(all.equal(a,b,tolerance=tol,check.attributes=FALSE))
# Figure 1 example: one observed toxicity, two patients with 1/3 follow-up.
e <- tite_miso_endpoint(c(1,1,1),c(0,0,0),c(1,1,0),c(.5,2,3),1,3,1)
stopifnot(near(e$n,5/3),near(e$y,1),identical(e$observed,c(TRUE,FALSE,FALSE)))
e2 <- tite_miso_endpoint(c(1,1,1),c(0,0,0),c(1,1,0),c(.5,2,3),3,3,1)
stopifnot(near(e2$n,3),near(e2$y,2),all(e2$observed))
# Distinct endpoint maturity: each endpoint resolved in 2/3 but jointly only 1/3.
stopifnot(!tite_miso_ready(c(TRUE,TRUE,FALSE),c(FALSE,TRUE,TRUE),rep(TRUE,3),"joint"),
  tite_miso_ready(c(TRUE,TRUE,FALSE),c(FALSE,TRUE,TRUE),rep(TRUE,3),"marginal"),
  !tite_miso_ready(c(TRUE,FALSE),c(TRUE,FALSE),rep(TRUE,2),"joint"))
# Strict monotone closure, including failures at the ends of tried dose ranges.
a <- tite_miso_admissible(c(10,10,10),c(10,0,0),c(10,10,10),c(10,10,10))
stopifnot(length(a$toxicity)==0L)
a <- tite_miso_admissible(c(10,10,10),c(0,0,0),c(10,10,10),c(10,10,0))
stopifnot(length(a$efficacy)==0L)
# Fractional likelihood, zero exponents and zero information.
stopifnot(near(tite_miso_loglik(1,5/3,.6),log(.6)+(2/3)*log(.4)),
  near(tite_miso_loglik(c(0,1),c(1,1),c(0,1)),0),
  all(is.finite(tite_miso_plateau_aic(c(2.5,3.2,0),c(1,2,0)))),
  which.min(tite_miso_plateau_aic(c(10,10,10),c(6,6,6)))==1L)
# Event distributions: verify marginal risk and conditional half-window fraction.
set.seed(202304)
for (fam in 1:3) {
  a <- tite_miso_event(30000,.6,fam,.3,3)
  stopifnot(abs(mean(a$event)-.6)<.02,all(a$time>=0 & a$time<=3),
    abs(mean(a$time[a$event==1]<=1.5)-(if (fam==1L) .5 else .3))<.025)
  zero <- tite_miso_event(10,0,fam,.5,3)
  stopifnot(all(zero$event==0),all(zero$time==3))
}
# Different windows, accruals and arrival families. Verify output invariants.
args <- list(ttox=c(.03,.1,.2,.4),teff=c(.4,.6,.6,.6),ntrial=30,ncohort=7,
  maxt1=2,maxt2=4,accrual=3,dist3=2,return_trials=TRUE)
set.seed(11); a <- do.call(TITE_mISO.oc,args)
set.seed(11); b <- do.call(TITE_mISO.oc,args)
stopifnot(identical(a,b),near(sum(a$prob.select)+a$prob.stop,100),
  near(sum(a$percent.pts),100),near(a$percent.overd,a$percent.pts[4]),
  near(a$num.overd,a$number.pts[4]),near(a$prob.overd,a$prob.select[4]),
  all(a$trials$summary$n<=21),all(a$trials$summary$n>=3),
  all(a$trials$summary$followup>=a$trials$summary$duration),
  a$prob.early.stop<=a$prob.stop)
for (h in a$trials$decisions) {
  stopifnot(all(diff(h$decision_time)>0),all(abs(diff(h$dose))<=1),
    all(h$resolved_both > h$n_current/2))
  if (nrow(h)==7L) stopifnot(tail(h$resolved_both,1)==tail(h$n_current,1))
}
# One cohort, all endpoints mature at final analysis (including unequal windows).
set.seed(12); a <- TITE_mISO.oc(0,1,cohortsize=1,ncohort=1,ntrial=5,
  dist1=1,dist2=1,maxt1=2,maxt2=4,return_trials=TRUE)
stopifnot(near(a$trial.dur,4),near(a$trial.dur.followup,4),a$prob.early.stop==0)
# All-toxic and all-futile single dose: deterministic early stop.
set.seed(13); a <- TITE_mISO.oc(1,0,ncohort=5,ntrial=5,dist1=1,dist2=1,muT=.8,muE=.8)
stopifnot(near(a$prob.stop,100),near(a$prob.early.stop,100),near(a$percent.overd,100),near(a$total.pts,3))
# Invalid inputs must fail cleanly.
stopifnot(inherits(try(TITE_mISO.oc(c(.1,.2),.5,ntrial=1),silent=TRUE),"try-error"),
  inherits(try(TITE_mISO.oc(.1,1,ntrial=1),silent=TRUE),"try-error"))
cat("All TITE-mISO smoke tests passed.\n")
