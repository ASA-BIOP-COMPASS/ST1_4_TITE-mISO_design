# TITE-mISO: time-to-event modified isotonic regression-based design
# Published as mISO-B in Qiu et al. (2023), Contemporary Clinical Trials 127:107139.
# https://doi.org/10.1016/j.cct.2023.107139
# Corrected adaptation of the supplied delayed-outcome simulation code.
# See docs/implementation_notes.md for implementation choices and validation status.

# Independent event-time generator: F(T)=p, F(T/2)=alpha*p for families 2/3.
# For the uniform family, conditional event times are uniform on (0,T).
tite_miso_event <- function(n, p, dist, alpha, window) {
  event <- stats::rbinom(n, 1L, p)
  time <- rep(window, n)  # non-events become known at the window end
  k <- sum(event)
  if (k > 0L) {
    u <- stats::runif(k)
    if (dist == 1L) {
      time[event == 1L] <- window * u
    } else if (dist == 2L) {
      # Conditional inverse CDF, avoiding sampling beyond the assessment window.
      h <- -log1p(-p)
      hhalf <- -log1p(-alpha * p)
      shape <- (log(h) - log(hhalf)) / log(2)
      time[event == 1L] <- window * exp((log(-log1p(-u * p)) - log(h)) / shape)
    } else {
      logodds <- stats::qlogis(p)
      shape <- (logodds - stats::qlogis(alpha * p)) / log(2)
      time[event == 1L] <- window * exp((stats::qlogis(u * p) - logodds) / shape)
    }
  }
  list(event = event, time = time)
}

# Summarize only information available at the common calendar decision time.
# Resolved endpoints (event or completed event-free window) receive weight 1;
# unresolved endpoints receive follow-up/window, with no observed event.
tite_miso_endpoint <- function(dose, entry, event, event_time, now, window, J) {
  follow <- pmax(0, pmin(now - entry, window))
  observed <- entry + event_time <= now + 1e-10 * window
  weight <- ifelse(observed, 1, follow / window)
  y <- vapply(seq_len(J), function(j) sum(event[dose == j & observed]), numeric(1))
  ess <- vapply(seq_len(J), function(j) sum(weight[dose == j]), numeric(1))
  list(n = ess, y = y, observed = observed)
}

# Monotone admissibility on consecutively tried doses (never drop zero ESS doses).
tite_miso_admissible <- function(nt, yt, ne, ye, phiT=.3, muT=.95,
                                 phiE=.5, muE=.8, alphaT=.5, betaT=.5,
                                 alphaE=.5, betaE=.5) {
  J <- length(nt)
  pt <- stats::pbeta(phiT, alphaT + yt, betaT + nt - yt, lower.tail = FALSE)
  pe <- stats::pbeta(phiE, alphaE + ye, betaE + ne - ye)
  unsafe <- which(pt > muT)
  futile <- which(pe > muE)
  jT <- if (length(unsafe)) min(unsafe) else J + 1L
  jE <- if (length(futile)) max(futile) else 0L
  AT <- which(seq_len(J) < jT)
  AE <- which(seq_len(J) > jE)
  list(toxicity = AT, efficacy = AE, overall = intersect(AT, AE),
       tox_prob = pt, eff_prob = pe)
}

# Fractional binomial log kernel. Mask zero exponents to avoid 0 * log(0).
tite_miso_loglik <- function(y, n, p) {
  z <- n - y
  sum(y[y > 0] * log(p[y > 0])) + sum(z[z > 0] * log1p(-p[z > 0]))
}

# Weighted collapse-then-split AIC with the nominal candidate-group penalty.
# Candidate starts are enumerated over all tried doses; zero-information groups
# have no likelihood contribution. Interpolate monotone estimates across them.
tite_miso_plateau_aic <- function(n, y) {
  J <- length(n)
  vapply(seq_len(J), function(l) {
    before <- seq_len(l - 1L)
    tail <- l:J
    w <- c(n[before], sum(n[tail]))
    s <- c(y[before], sum(y[tail]))
    keep <- which(w > 0)
    fit <- numeric(l)
    if (length(keep)) {
      q <- s[keep] / w[keep]
      fitted <- if (length(keep) == 1L) q else Iso::pava(y=q, w=w[keep])
      for (g in seq_len(l)) {
        prior <- which(keep <= g)
        fit[g] <- if (length(prior)) fitted[max(prior)] else fitted[1L]
      }
    }
    p <- c(fit[before], rep(fit[l], length(tail)))
    p <- pmin(1, pmax(0, p))
    2 * l - 2 * tite_miso_loglik(y, n, p)
  }, numeric(1))
}

# Strict majority, consistent with the published trial illustration; joint means
# the SAME patients have resolved both endpoints. Marginal is an optional
# sensitivity setting matching the separate counts in the supplied simulator.
tite_miso_ready <- function(e, t, current, maturity_rule="joint") {
  if (maturity_rule == "joint") {
    sum(e[current] & t[current]) > sum(current) / 2
  } else {
    sum(e[current]) > sum(current) / 2 && sum(t[current]) > sum(current) / 2
  }
}

#' Simulate TITE-mISO operating characteristics.
#' @param ttox,teff Equal-length probability vectors, ordered by dose.
#' @param cohortsize,ncohort,ntrial Positive integers; maximum N=cohortsize*ncohort.
#' @param phiT,muT Toxicity limit and posterior exclusion cutoff.
#' @param phiE,muE Efficacy floor and posterior exclusion cutoff.
#' @param alphaT,betaT,alphaE,betaE Positive beta prior parameters.
#' @param dist1,dist2 Efficacy/toxicity time distribution: 1 uniform, 2 Weibull,
#'   3 log-logistic. For 2/3, true probabilities must be <1 (0 is supported).
#' @param dist3 Arrival gap distribution: 1 uniform, 2 exponential.
#' @param alpha1,alpha2 Conditional event fraction by half-window for families 2/3.
#' @param maxt1,maxt2 Efficacy and toxicity assessment windows in common time units.
#' @param accrual Expected patients per time unit in the absence of suspensions.
#' @param maturity_rule "joint" (default) or "marginal" (sensitivity).
#' @param return_trials Include simulated per-trial summaries and decision histories.
#' @return List of percentages (0--100), sample sizes, and mean durations.
#'   prob.stop is no final OBD; prob.early.stop is explicit early termination.
#'   trial.dur is time to stopping/selection decision; trial.dur.followup includes
#'   the full scheduled follow-up after enrollment even after early stopping.
#' @examples
#' set.seed(202304)
#' TITE_mISO.oc(c(.03,.1,.2,.3,.4,.5), c(.4,.6,.6,.6,.6,.6), ntrial=100)
TITE_mISO.oc <- function(ttox, teff, cohortsize=3, ncohort=20, ntrial=5000,
                         phiT=.3, muT=.95, phiE=.5, muE=.8,
                         alphaT=.5, betaT=.5, alphaE=.5, betaE=.5,
                         dist1=2, dist2=2, dist3=1, alpha1=.5, alpha2=.5,
                         maxt1=3, maxt2=3, accrual=2,
                         maturity_rule=c("joint", "marginal"), return_trials=FALSE) {
  if (!requireNamespace("Iso", quietly=TRUE))
    stop('Install the Iso package: install.packages("Iso")', call.=FALSE)
  maturity_rule <- match.arg(maturity_rule)
  positive <- function(x) is.numeric(x) && length(x)==1L && is.finite(x) && x>0
  integer_pos <- function(x) positive(x) && x==floor(x) && x<=.Machine$integer.max
  interior <- function(x) positive(x) && x<1
  rates <- function(x) is.numeric(x) && length(x)>0L && all(is.finite(x)) && all(x>=0 & x<=1)
  if (!rates(ttox) || !rates(teff) || length(ttox)!=length(teff)) stop("Provide equal-length probability vectors in [0,1].")
  if (!all(vapply(list(cohortsize,ncohort,ntrial),integer_pos,logical(1)))) stop("Cohort and trial counts must be positive integers.")
  if (cohortsize*ncohort > .Machine$integer.max) stop("Maximum sample size is too large.")
  if (!all(vapply(list(phiT,muT,phiE,muE,alpha1,alpha2),interior,logical(1)))) stop("Thresholds and half-window fractions must be in (0,1).")
  if (!all(vapply(list(alphaT,betaT,alphaE,betaE,maxt1,maxt2,accrual),positive,logical(1)))) stop("Priors, windows and accrual must be positive and finite.")
  if (!all(vapply(list(dist1,dist2,dist3),integer_pos,logical(1))) ||
      !dist1 %in% 1:3 || !dist2 %in% 1:3 || !dist3 %in% 1:2) stop("Invalid distribution code.")
  if ((dist1!=1 && any(teff==1)) || (dist2!=1 && any(ttox==1))) stop("Probability 1 requires uniform event times; finite Weibull/log-logistic calibration is undefined at 1.")
  if (!is.logical(return_trials) || length(return_trials)!=1L || is.na(return_trials)) stop("return_trials must be TRUE or FALSE.")
  if (!is.finite(2/accrual) || 2/accrual == 0) stop("Accrual rate is outside numerical range.")

  J <- length(ttox)
  dselect <- integer(ntrial)
  stopped <- logical(ntrial)
  N <- matrix(0, nrow=ntrial, ncol=J)
  decision_duration <- followup_duration <- numeric(ntrial)
  histories <- if (return_trials) vector("list", ntrial) else NULL
  gap <- function() {
    if (dist3==1L) stats::runif(1,0,2/accrual) else stats::rexp(1,rate=accrual)
  }
  screen <- function(t,e,highest) {
    idx <- seq_len(highest)
    tite_miso_admissible(t$n[idx],t$y[idx],e$n[idx],e$y[idx],phiT,muT,phiE,muE,alphaT,betaT,alphaE,betaE)
  }
  select <- function(e,highest,A) {
    if (!length(A)) return(0L)
    idx <- seq_len(highest)
    A[which.min(tite_miso_plateau_aic(e$n[idx],e$y[idx])[A])]
  }
  for (trial in seq_len(ntrial)) {
    dose <- integer(0); entry <- ye <- yt <- et <- tt <- numeric(0)
    now <- 0; d <- 1L
    history <- list()
    for (i in seq_len(ncohort)) {
      # First member enters at the previous decision/arrival time; subsequent
      # members arrive with independent gaps. No interim decisions within cohort.
      arrivals <- now + c(0,cumsum(if (cohortsize>1L) replicate(cohortsize-1L,gap()) else numeric(0)))
      e_new <- tite_miso_event(cohortsize,teff[d],dist1,alpha1,maxt1)
      t_new <- tite_miso_event(cohortsize,ttox[d],dist2,alpha2,maxt2)
      entry <- c(entry,arrivals); dose <- c(dose,rep(d,cohortsize))
      ye <- c(ye,e_new$event); et <- c(et,e_new$time)
      yt <- c(yt,t_new$event); tt <- c(tt,t_new$time)
      now <- max(arrivals)
      highest <- max(dose); current <- dose==d
      if (i==ncohort) {
        # A common final calendar time, after both assessment windows.
        now <- now + max(maxt1,maxt2)
        e <- tite_miso_endpoint(dose,entry,ye,et,now,maxt1,J)
        t <- tite_miso_endpoint(dose,entry,yt,tt,now,maxt2,J)
        adm <- screen(t,e,highest)
        dselect[trial] <- select(e,highest,adm$overall)
        next_d <- 0L
      } else {
        # Preserve the supplied arrival-opportunity suspension mechanism.
        repeat {
          next_time <- now + gap()
          if (!is.finite(next_time) || next_time <= now) stop("Arrival time failed to advance; check time scale and accrual.")
          now <- next_time
          e <- tite_miso_endpoint(dose,entry,ye,et,now,maxt1,J)
          t <- tite_miso_endpoint(dose,entry,yt,tt,now,maxt2,J)
          if (tite_miso_ready(e$observed,t$observed,current,maturity_rule)) break
        }
        adm <- screen(t,e,highest)
        # Explore when the highest tried dose is safe. Move one level only,
        # including if updated delayed data reopen a higher tried dose.
        if (highest<J && highest %in% adm$toxicity) {
          next_d <- d+1L
        } else {
          obd <- select(e,highest,adm$overall)
          next_d <- if (obd==0L) 0L else d+sign(obd-d)
        }
        if (next_d==0L) stopped[trial] <- TRUE
      }
      if (return_trials) history[[i]] <- data.frame(cohort=i,dose=d,next_dose=next_d,
        decision_time=now,n_current=sum(current),resolved_E=sum(e$observed[current]),
        resolved_T=sum(t$observed[current]),resolved_both=sum((e$observed & t$observed)[current]))
      if (next_d==0L) break
      d <- next_d
    }
    N[trial,] <- tabulate(dose,nbins=J)
    decision_duration[trial] <- now
    followup_duration[trial] <- max(now,max(entry)+max(maxt1,maxt2))
    if (return_trials) histories[[trial]] <- do.call(rbind,history)
  }
  selection <- tabulate(dselect+1L,nbins=J+1L)/ntrial*100
  allocation <- colMeans(N/rowSums(N))*100
  mean_n <- colMeans(N); toxic <- ttox>phiT
  result <- list(prob.select=selection[-1L],prob.stop=selection[1L],
    percent.pts=allocation,number.pts=mean_n,total.pts=sum(mean_n),
    true.toxicity.miso=ttox,true.efficacy.miso=teff,
    prob.overd=sum(selection[-1L][toxic]),num.overd=sum(mean_n[toxic]),
    percent.overd=sum(allocation[toxic]),prob.early.stop=mean(stopped)*100,
    trial.dur=mean(decision_duration),trial.dur.followup=mean(followup_duration))
  if (return_trials) result$trials <- list(summary=data.frame(selected=dselect,
    early_stop=stopped,n=rowSums(N),duration=decision_duration,followup=followup_duration),
    allocation=N,decisions=histories)
  class(result) <- "UNITED"
  result
}
