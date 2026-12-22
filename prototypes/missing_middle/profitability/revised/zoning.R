# EXPLORATORY / ILLUSTRATIVE — outside the canonical rebuild; supports linked research notes.
# Purpose: Predict permitted development under Chicago and Portland zoning rules for model comparisons.
# Inputs (observed/estimated/assumed): Observed zoning and site characteristics plus estimated profitability models; zoning translation and limits are assumptions.
# Outputs: Zoning-screen and model comparison intermediates.
# Pipeline position: no automatic rebuild stage; run manually to reproduce the linked exploratory analysis.
# Documentation: profitability/revised/zoning.md; see prototypes/missing_middle/README.md for dependencies and order.
# Run from repository root: Rscript prototypes/missing_middle/profitability/revised/zoning.R

# Change permissions in the frozen Chicago model. No Portland outcomes are
# used to fit prices, activity, project sizes or zoning coefficients.
suppressPackageStartupMessages({library(data.table);library(bit64)})
setDTthreads(4)
root <- "prototypes/missing_middle/"
out <- paste0(root,"profitability/revised/")
cache <- "data/cache/middle_profit/"
load_fit <- function(k) readRDS(paste0(cache,k,".rds"))
d <- load_fit("revised")
x <- d$x
test <- which(!x$early)
x <- x[test]
m <- load_fit("unmasked")[test,]
activity <- load_fit("activity_fit")
size <- load_fit("size_fit")
p <- unname(load_fit("history_probs")$combined)
term <- function(v) asinh(pmax(-2e6,pmin(2e6,v))/1e5)
beta <- c(0,activity[paste0("factor(cap)",2:6)])
stopifnot(length(p)==nrow(x),!anyNA(beta),all(p>0 & p<1))
# Recover each site's fixed part of the fitted 3-year log odds. This keeps
# prior construction, existing use, value and area unchanged in each test.
x[,fixed:=qlogis(1-(1-p)^(3/2))-beta[cap]-activity[['score']]*term(revised)]
predict_rule <- function(i,limit,area,profit_only=FALSE) {
  n <- length(i)
  limit <- rep_len(limit,n)
  ok <- outer(limit,1:6,">=") & outer(area,c(2000,850*(2:6)),">=")
  v <- m[i,,drop=FALSE]
  v[!ok] <- -Inf
  top <- v[cbind(seq_len(n),max.col(v,ties.method="first"))]
  lp <- x$fixed[i]+beta[if(profit_only) rep(1,n) else limit]+activity[['score']]*term(top)
  prob <- 1-(1-plogis(lp))^(2/3)
  delta <- asinh((v-top)/1e5)
  delta[!ok] <- 0
  utility <- matrix(c(0,size[1:5]),n,6,byrow=TRUE)+
    size[6]*outer(rowSums(ok),1:6,"==")+size[7]*delta
  utility[!ok] <- -Inf
  weights <- exp(utility)
  weights <- weights/pmax(rowSums(weights),1e-100)
  data.table(sites=prob,units=prob*as.vector(weights%*%(1:6)),four=weights[,4])
}
original <- predict_rule(seq_len(nrow(x)),x$cap,x$area)
stopifnot(max(abs(original$sites-p))<1e-9,
          abs(sum(original$units)-fread(paste0(out,"combined_sizes.csv"))[model=="combined",sum(expected_homes)])<1e-5)
# Require a feasible one-home option under either regime. Within census tract
# and use, match lots in 500 sf bins; give each pair of groups overlap weight.
city <- fread("data/cache/il_middle_blocks.csv",select=c("GEOID20","place_key","HOUSING20","ALAND20"),
              colClasses=c(GEOID20="character",place_key="character"))[place_key=="14000" & HOUSING20>0 & ALAND20>0]
i <- which(as.character(x$block) %in% city$GEOID20 & x$area>=2000 &
           ((x$zone_group=="RS" & x$cap==1) | (x$zone_group=="RT" & x$cap>=2)))
stopifnot(length(i)>100000)
one <- predict_rule(i,1,x$area[i])
econ <- predict_rule(i,x$cap[i],x$area[i],TRUE)
pool <- data.table(use=x$use[i],tract=x$tract[i],sf=x$lot_sf[i],rt=x$zone_group[i]=="RT",
     observed_sites=as.integer(x$after[i]>0),observed_units=pmin(x$after[i],6),
     fitted_sites=p[i],fitted_units=original$units[i],one_sites=one$sites,one_units=one$units,
     econ_sites=econ$sites,econ_units=econ$units)
stopifnot(max(abs(pool[!rt==TRUE,fitted_sites-one_sites]))<1e-9)
match_cells <- function(w) {
  t <- pool[,.(n=.N,obs=sum(observed_sites),sites=mean(observed_sites),units=mean(observed_units),
       predicted=mean(fitted_sites),homes=mean(fitted_units),single=mean(one_sites),
       econ=mean(econ_sites),econ_units=mean(econ_units)),
       by=.(use,tract,bin=floor(sf/w),rt)]
  t <- merge(t[rt==FALSE],t[rt==TRUE],by=c("use","tract","bin"),suffixes=c("0","1"))
  t[,weight:=n0*n1/(n0+n1)]
  t
}
ratio <- function(t,w) {
  t[,{
    avg <- function(v) weighted.mean(v,weight)
    a <- c(avg(sites0),avg(predicted0),avg(single1),avg(single1))
    b <- c(avg(sites1),avg(predicted1),avg(predicted1),avg(econ1))
    u <- c(avg(units0),avg(homes0),avg(single1),avg(single1))
    v <- c(avg(units1),avg(homes1),avg(homes1),avg(econ_units1))
    data.table(bin=w,tracts=uniqueN(tract),rs=sum(n0),rt=sum(n1),rs_active=sum(obs0),rt_active=sum(obs1),
       method=c("observed","predicted_groups","same_lots","profit_only"),
       sites0_1000=a*1000,sites1_1000=b*1000,size0=u/a,size1=v/b,activity=b/a,size=(v/b)/(u/a),homes=v/u)
  },by=use]
}
ch <- rbindlist(lapply(c(250,500,1000),function(w) ratio(match_cells(w),w)))
print(ch[bin==500])
stopifnot(nrow(ch)==24,max(abs(ch$activity*ch$size-ch$homes))<1e-8)
fwrite(ch,paste0(out,"zoning_chicago.csv"))
# Conditional on the observed lots, resample whole tracts. Keep fitted
# coefficients fixed; the intervals do not include model-estimation error.
set.seed(42)
ci <- match_cells(500)[,{
  g <- .SD[,lapply(.SD,function(z) sum(z*weight)),by=tract,
           .SDcols=c("sites0","sites1","units0","units1","predicted0","predicted1","homes0","homes1")]
  mat <- as.matrix(g[,-1])
  runs <- replicate(2000,{
    a <- colSums(mat[sample.int(nrow(mat),replace=TRUE),,drop=FALSE])
    c(obs_sites=a[2]/a[1],obs_units=a[4]/a[3],site_gap=a[2]/a[1]-a[6]/a[5],
      unit_gap=a[4]/a[3]-a[8]/a[7])
  })
  data.table(stat=c("activity","homes","activity minus fitted","homes minus fitted"),
             low=apply(runs,1,quantile,.025),high=apply(runs,1,quantile,.975))
},by=use]
print(ci)
fwrite(ci,paste0(out,"zoning_intervals.csv"))

# Portland is a transfer check, not a causal estimate. Benchmark annual
# activity against the observed pre-period pace. Chicago supplies the change
# in activity and the post-policy size distribution, never the Portland outcomes.
con <- DBI::dbConnect(RSQLite::SQLite(),"data/raw/portland_rip/site_screen.gpkg",flags=RSQLite::SQLITE_RO)
lots <- as.data.table(DBI::dbGetQuery(con,"select TLID,LANDUSE as prior,sqft,[2021_07] as zone
 from sites where [2021_07] in ('R5','R7','R2.5') and z2021_08=0 and LANDUSE in ('SFR','VAC')"))
DBI::dbDisconnect(con)
lots[,use:=ifelse(prior=="SFR","single-family","vacant")]
lots[,eligible:=sqft>=fcase(zone=="R5",4500,zone=="R7",5000,default=3200)]
events <- fread("data/raw/portland_rip/site_year.csv")[year>=2019 & use %in% c("SFR","VAC")]
stopifnot(!anyDuplicated(lots$TLID),all(events$TLID %in% lots$TLID))
# Coarsen tail bins for common support. Replicate the Portland land mix using
# Chicago single-capacity lots of the same prior use and area band.
band <- function(v) pmax(5,pmin(20,floor(v/500)))
lots[,bin:=band(sqft)]
j <- i[x$cap[i]==1]
donors <- data.table(use=x$use[j],bin=band(x$lot_sf[j]))
for(k in c(1L,2L,3L,4L,6L)) {
  pred <- predict_rule(j,k,3*x$lot_sf[j])
  # Convert two-year site probabilities to one-year equivalents.
  donors[,(paste0("a",k)):=1-sqrt(1-pred$sites)]
  donors[,(paste0("four",k)):=pred$four*get(paste0("a",k))]
  donors[,(paste0("u",k)):=pred$units/pred$sites*get(paste0("a",k))]
}
donors <- donors[,c(list(n=.N),lapply(.SD,mean)),by=.(use,bin)]
predict_pdx <- function(group,restricted,old,new,start) {
  frame <- lots[use==group]
  if(restricted) frame <- frame[eligible==TRUE & between(sqft,4000,6000)]
  t <- merge(frame[,.N,by=.(use,bin)],donors,by=c("use","bin"),all.x=TRUE)
  if(anyNA(t$n)) print(t[is.na(n)])
  stopifnot(!anyNA(t$n))
  ratio <- sum(t$N*t[[paste0("a",new)]])/sum(t$N*t[[paste0("a",old)]])
  size1 <- sum(t$N*t[[paste0("u",new)]])/sum(t$N*t[[paste0("a",new)]])
  e <- events[TLID %in% frame$TLID]
  pre <- e[year<2021]; post <- e[year>=start]
  a0 <- nrow(pre)/2
  a1 <- nrow(post)/(2026-start)
  four_share <- sum(t$N*t[[paste0("four",new)]])/sum(t$N*t[[paste0("a",new)]])
  data.table(use=group,subset=if(restricted)"4k-6k above cutoff" else "all",lots=nrow(frame),
     first=start,old,new,pre_sites=a0,post_sites=a1,pred_sites=a0*ratio,
     pre_size=mean(pre$units),post_size=mean(post$units),pred_size=size1,
     pre_homes=sum(pre$units)/2,post_homes=sum(post$units)/(2026-start),pred_homes=a0*ratio*size1,
     pre_four=sum(pre$units==4)/2,post_four=sum(post$units==4)/(2026-start),
     pred_four=a0*ratio*four_share,fixed_sites_homes=a0*size1,post_capped=sum(pmin(post$units,new))/(2026-start))
}
pdx <- rbindlist(lapply(c("single-family","vacant"),function(g)
  rbindlist(lapply(c(TRUE,FALSE),function(restrict)
    rbindlist(lapply(c(2021,2022),function(yr)
      rbindlist(lapply(c(1,2),function(base)
        rbindlist(lapply(c(3,4,6),function(cap) predict_pdx(g,restrict,base,cap,yr)))))))))))
print(pdx[subset=="all" & first==2021 & new==4])
house <- pdx[subset=="all" & first==2021 & use=="single-family"]
stopifnot(all(house$pre_sites==103),all(house$post_sites==101.2),all(house$post_homes==304.4))
pdx[, `:=`(observed_gain=post_homes-pre_homes,forecast_gain=pred_homes-pre_homes,
           from_sites=(pred_sites-pre_sites)*pre_size,from_size=pred_sites*(pred_size-pre_size))]
stopifnot(nrow(pdx)==48,all(abs(pdx$from_sites+pdx$from_size-pdx$forecast_gain)<1e-8),
          all(pdx$pred_four<=pdx$pred_sites))
fwrite(pdx,paste0(out,"zoning_portland.csv"))
