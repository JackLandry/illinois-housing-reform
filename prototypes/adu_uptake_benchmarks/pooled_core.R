# Shared pooled model specification and prediction functions.
suppressPackageStartupMessages({library(mgcv);library(tidyverse)})
set.seed(20261220)
base <- "prototypes/adu_uptake_benchmarks"; out <- file.path(base,"output"); cache <- "data/cache/adu_benchmarks"
base_features <- c("log_value","owner_share","share_sf_detached","share_ba_plus","median_yr_built","share_no_vehicle")
CLIP <- c(.01,.99); CA_CAP <- .50; CA_LAST_YEAR <- 2022; NDRAW <- 2000
features <- base_features
# CA weight cap: California rows jointly carry at most CA_CAP of the total weight (rows are tract-years); weights have mean one.
cap_weights <- \(d) { ca <- d$state=="CA"; s <- mean(ca); if (s>CA_CAP && s<1) ifelse(ca,CA_CAP/s,(1-CA_CAP)/(1-s)) else rep(1,nrow(d)) }
prep <- \(d) d |> mutate(market=factor(city),st=factor(state),first=as.numeric(phase==1),second=as.numeric(phase==2),value=log_value-log(400000))

# open = "none" (six traits), "fixed" (adds open_share), "slope" (adds open_share with a state-varying slope)
fit_hier <- \(d,open="none") {
  d <- prep(d); d$wt <- cap_weights(d); feats <- c(base_features,if (open!="none") "open_share")
  terms <- c("offset(log(sf_homes_elig))",feats,if(any(d$first==1))"first","second","s(market,bs='re')","s(st,bs='re')","s(st,by=value,bs='re')",if (open=="slope") "s(st,by=open_share,bs='re')")
  m <- bam(reformulate(terms,"events"),data=d,weights=wt,family=nb(),discrete=TRUE,method="fREML",nthreads=1)
  stopifnot(isTRUE(m$converged),all(is.finite(coef(m))))
  list(m=m,d=d,feats=feats,bounds=lapply(d[feats],quantile,CLIP))
}
# Linear predictor for new rows. known=TRUE keeps the fitted state effect (city at the average); FALSE = unseen state (all random effects off).
lp <- \(fit,z,known=FALSE,noclip="log_value") {
  d <- fit$d; for (v in setdiff(fit$feats,noclip)) z[[v]] <- pmax(fit$bounds[[v]][1],pmin(fit$bounds[[v]][2],z[[v]]))
  z$value <- z$log_value-log(400000); z$first <- as.numeric(z$phase==1); z$second <- as.numeric(z$phase==2)
  z$market <- factor(levels(d$market)[1],levels=levels(d$market))
  use <- known && all(z$state %in% levels(d$st)); z$st <- factor(if (use) z$state else levels(d$st)[1],levels=levels(d$st))
  labs <- grep("^s\\((market|st)\\)",vapply(fit$m$smooth,\(s) s$label,""),value=TRUE);  # random-effect smooths only (keeps any value spline on)
   ex <- if (use) labs[!labs %in% c("s(st)","s(st):value","s(st):open_share")] else labs
  as.numeric(predict(fit$m,z,type="link",exclude=ex))
}
sd_re <- \(fit) { v <- invisible(gam.vcomp(fit$m,rescale=TRUE)); if (is.list(v)) v <- v$vc; v <- if (is.matrix(v)) setNames(v[,1],rownames(v)) else v; v }
