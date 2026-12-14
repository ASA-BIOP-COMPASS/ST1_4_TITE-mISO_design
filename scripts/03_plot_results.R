# Figures from newly simulated outputs; historical reference series labeled.
if (!file.exists("outputs/tables/paper_scenarios_dose.csv")) stop("Run scripts/02_paper_scenarios.R first.")
d <- utils::read.csv("outputs/tables/paper_scenarios_dose.csv")
s <- utils::read.csv("outputs/tables/paper_scenarios_summary.csv")
dir.create("outputs/figures",recursive=TRUE,showWarnings=FALSE)
grDevices::png("outputs/figures/selection_by_scenario.png",width=1800,height=1200,res=150)
old <- graphics::par(mfrow=c(2,3),mar=c(4,4,3,1))
for (id in sort(unique(d$scenario))) {
  a <- d[d$scenario==id,]
  graphics::barplot(rbind(a$selection_pct,a$published_selection_pct),beside=TRUE,
    names.arg=ifelse(a$dose==0,"None",paste0("D",a$dose)),ylim=c(0,110),
    col=c("#176B87","#AAB9CA"),border=NA,ylab="Selection (%)",main=paste("Scenario",id))
  if (id==1L) graphics::legend("topright",c("New simulation","Published TITE-mISO"),fill=c("#176B87","#AAB9CA"),bty="n",cex=.7)
}
graphics::par(old); grDevices::dev.off()
grDevices::png("outputs/figures/duration_by_scenario.png",width=1400,height=850,res=150)
old <- graphics::par(mar=c(5,5,3,1))
ref <- utils::read.csv("data/published_table2.csv")
comp <- ref[ref$design=="mISO-S",]; comp <- comp$duration_months[match(s$scenario,comp$scenario)]
mat <- rbind(s$duration_months,s$published_duration_months,comp)
graphics::barplot(mat,beside=TRUE,names.arg=paste0("S",s$scenario),
  col=c("#176B87","#78B8B0","#AAB9CA"),border=NA,ylim=c(0,1.25*max(mat)),
  ylab="Mean duration (months)",xlab="Scenario",main="New and published trial durations")
graphics::legend("topright",c("New TITE-mISO","Published TITE-mISO","Published mISO-S"),fill=c("#176B87","#78B8B0","#AAB9CA"),bty="n",cex=.85)
graphics::par(old); grDevices::dev.off()
