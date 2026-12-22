# EXPLORATORY / ILLUSTRATIVE — outside the canonical rebuild; supports linked research notes.
# Purpose: Plot the city comparison outputs for visual inspection.
# Inputs (observed/estimated/assumed): Previously generated comparison CSVs (observed/estimated inputs); chart labels and grouping are presentation choices.
# Outputs: Comparison plot image(s) in this directory.
# Pipeline position: no automatic rebuild stage; run manually to reproduce the linked exploratory analysis.
# Documentation: chicago.md; see prototypes/missing_middle/README.md for dependencies and order.
# Run from repository root: Rscript prototypes/missing_middle/plot_comparison.R

library(ggplot2)
root <- "prototypes/missing_middle"
d <- read.csv(file.path(root,"comparison_linked.csv"))
cities <- c("Chicago","Seattle","Cincinnati","Austin")
lines <- do.call(rbind,lapply(cities,function(city){
  x <- d[[paste0(city,"_20")]]
  fit <- d$august <= 2018
  data.frame(city, year=d$august, Portland=d$Portland_20,
             predicted=x*mean(d$Portland_20[fit])/mean(x[fit]))
}))
lines <- subset(lines, year<=2020)
p <- ggplot(lines,aes(year)) +
  annotate("rect",xmin=2018.5,xmax=2020.35,ymin=-Inf,ymax=Inf,fill="#f3f0e9") +
  geom_line(aes(y=predicted,colour="Comparison city"),linewidth=1.1) +
  geom_point(aes(y=predicted,colour="Comparison city"),size=2) +
  geom_line(aes(y=Portland,colour="Portland"),linewidth=1.3) +
  geom_point(aes(y=Portland,colour="Portland"),size=2.4) +
  scale_colour_manual(values=c("Comparison city"="#bb6824","Portland"="#126277"),breaks=c("Portland","Comparison city")) +
  facet_wrap(~city,ncol=2) + scale_x_continuous(breaks=2015:2020,labels=2015:2020) +
  scale_y_continuous(limits=c(0,310),breaks=c(0,90,180,270)) +
  labs(title="Every comparison city overpredicts Portland before reform",
       subtitle="Home demolitions linked to nearby new permits. Shading marks the two years held out of the fit.",
       x="Year beginning in August",y=NULL,colour=NULL,
       caption="Each comparison series is scaled to Portland’s 2015–18 average. The final year ends in July 2021.\nCitywide 20-meter matches are a proxy for redevelopment. Source: municipal permit records.") +
  theme_minimal(base_size=12)+theme(legend.position="top",legend.justification="left",
  plot.title=element_text(face="bold",size=16),strip.text=element_text(face="bold",hjust=0),
  panel.grid.minor=element_blank(),panel.grid.major.x=element_blank(),plot.caption=element_text(hjust=0),
  plot.margin=margin(14,18,14,18))
ggsave(file.path(root,"comparison.png"),p,width=9.3,height=6.2,dpi=155,bg="white")
