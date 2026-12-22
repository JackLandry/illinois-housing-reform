# EXPLORATORY / ILLUSTRATIVE — outside the canonical rebuild; supports linked research notes.
# Purpose: Plot Portland annual permits and site-year outcomes.
# Inputs (observed/estimated/assumed): Previously generated Portland annual/site-year CSVs (observed records with modeled grouping).
# Outputs: Portland diagnostic plot image(s).
# Pipeline position: no automatic rebuild stage; run manually to reproduce the linked exploratory analysis.
# Documentation: longitudinal.md; see prototypes/missing_middle/README.md for dependencies and order.
# Run from repository root: Rscript prototypes/missing_middle/plot_portland.R

library(ggplot2)
root <- "prototypes/missing_middle"
a <- subset(read.csv(file.path(root, "portland_annual.csv")), sample=="SFR" & august>=2019)
labs <- c("Active tax lots", "Primary homes per active lot", "Primary homes permitted")
d <- do.call(rbind, lapply(seq_along(labs), function(i) {
  data.frame(year=a$august, metric=labs[i], value=a[[c("sites","mean","units")[i]]])
}))
d$metric <- factor(d$metric, levels=labs)
d$label <- ifelse(d$metric==labs[2], sprintf("%.2f", d$value), as.character(d$value))
p <- ggplot(d, aes(year,value)) +
  geom_vline(xintercept=2020.5, colour="#728197", linetype=2) +
  geom_col(aes(fill=year>=2021), width=.68) +
  geom_text(aes(label=label), vjust=-.4, size=4, colour="#182c41") +
  scale_fill_manual(values=c("#8393A8","#00776E"),guide="none") +
  facet_wrap(~metric,ncol=1,scales="free_y") +
  scale_y_continuous(expand=expansion(mult=c(0,.22))) +
  scale_x_continuous(breaks=a$august,labels=paste0(a$august,"–",substr(a$august+1,3,4))) +
  labs(title="Portland permitted more homes per active lot",
       subtitle="Each year runs from August to July. Green bars begin with the August 2021 reform.",
       caption="Portland residential permits linked to circa-2020 single-family tax lots in R2.5, R5 and R7.\nExcludes constrained sites and accessory units. Counts include sites with more than six homes.") +
  theme_minimal(base_size=13) +
  theme(axis.title=element_blank(),axis.text.y=element_blank(),panel.grid=element_blank(),
        strip.text=element_text(hjust=0,face="bold",colour="#182c41"),
        text=element_text(colour="#182c41"),plot.title=element_text(face="bold",size=19),
        axis.text.x=element_text(colour="#354961"),plot.caption=element_text(hjust=0,margin=margin(t=14)),
        plot.margin=margin(16,20,16,20),panel.spacing=grid::unit(12,"pt"))
ggsave(file.path(root,"portland_annual.png"),p,width=9,height=7,dpi=160,bg="white")
