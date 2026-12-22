# Extension through 2025. Run after estimate.R, which writes cache/clean.csv.
# Ring 1 gained eligibility in Sep 2013, ring 2 in Sep 2015, and ring 3 (the rest
# of eligible B/C/D/M land within a half mile) only under the July 2022 Connected
# Communities Ordinance. Ring 3 is therefore an untreated comparison through the
# period ending Sep 14, 2022. Later periods compare rings that are all eligible.
library(data.table)
library(fixest)
p=fread("cache/clean.csv")[keep==TRUE]
p[,date:=as.IDate(date)]
# Years run from Sep 15, so the 2013 (Sep 11) and 2015 (Sep 24) votes fall at the
# start of periods 2013 and 2015. Period 2021 ends Sep 14, 2022, eight weeks after
# the Connected Communities Ordinance took effect.
p[,period:=year(date)-(month(date)<9 | month(date)==9 & mday(date)<15)]
p=p[period>=2010 & period<=2024]
clean_end=2021
panel=function(x,districts=sort(unique(p$district))){
 d=merge(CJ(district=districts,ring=1:3,period=2010:2024),
  x[,.(y=sum(units),projects=.N),by=.(district,ring,period)],all.x=TRUE)
 d[is.na(y),`:=`(y=0,projects=0)]
 d[,`:=`(dr=paste(district,ring),dp=paste(district,period))]
 d
}
event=function(d,model){
 f=y~i(period,ring==1,ref=2012)+i(period,ring==2,ref=2012)|dr+dp
 fit=if(model=="ols") feols(f,d,cluster=~district) else fepois(f,d,cluster=~district)
 b=coef(fit); v=vcov(fit)
 info=data.table(term=names(b),estimate=b,se=sqrt(diag(v)))
 info[,`:=`(ring=as.integer(sub(".*ring == ([12]).*","\\1",term)),period=as.integer(sub("period::([0-9]{4}).*","\\1",term)))]
 combo=function(ring_,from,to){
   w=as.numeric(info$ring==ring_ & info$period>=from & info$period<=to); w=w/sum(w)
   c(estimate=sum(w*b),se=sqrt(drop(t(w)%*%v%*%w)))
 }
 pre=info[period<2012 | ring==2 & period %in% 2013:2014]
 wald=function(rows){ k=match(rows$term,names(b)); bb=b[k]; vv=v[k,k]; drop(t(bb)%*%solve(vv)%*%bb) }
 list(fit=fit,info=info,pooled=rbind(
   data.table(contrast="ring 1 vs 3, Sep 2013-Sep 2022",t(combo(1,2013,clean_end))),
   data.table(contrast="ring 2 vs 3, Sep 2015-Sep 2022",t(combo(2,2015,clean_end))),
   data.table(contrast="ring 1 vs 3, first five years (2013-2017)",t(combo(1,2013,2017))),
   data.table(contrast="ring 2 vs 3, first five years (2015-2019)",t(combo(2,2015,2019))),
   data.table(contrast="ring 1 vs 3, 2013-2014 (only ring 1 eligible)",t(combo(1,2013,2014))),
   data.table(contrast="placebo: ring 2 vs 3, 2013-2014 (ring 2 not yet eligible)",t(combo(2,2013,2014))),
   data.table(contrast="ring 1 vs 3, after CCO (2022-2024)",t(combo(1,2022,2024))),
   data.table(contrast="ring 2 vs 3, after CCO (2022-2024)",t(combo(2,2022,2024)))),
  pretest=c(chi2=wald(pre),df=nrow(pre),p=pchisq(wald(pre),nrow(pre),lower.tail=FALSE)))
}
variants=list(
 main=list(x=p,d=NULL),
 density=list(x=p[class=="density"],d=NULL),
 parking=list(x=p[class=="parking"],d=NULL),
 exclude_central=list(x=p[district!="Central"],d=setdiff(sort(unique(p$district)),"Central")),
 cap_250=list(x=copy(p)[,units:=pmin(units,250L)],d=NULL))
out=list(); events=list(); tests=list()
for(v in names(variants)){
 d=if(is.null(variants[[v]]$d)) panel(variants[[v]]$x) else panel(variants[[v]]$x,variants[[v]]$d)
 for(m in c("ols","poisson")){
  r=event(d,m)
  base=d[period %in% 2010:2012,.(ring_mean=mean(y)*16/uniqueN(d$district)),by=ring]
  out[[paste(v,m)]]=cbind(variant=v,model=m,r$pooled)
  events[[paste(v,m)]]=cbind(variant=v,model=m,r$info[,.(ring,period,estimate,se)])
  tests[[paste(v,m)]]=data.table(variant=v,model=m,t(r$pretest))
 }
}
pooled=rbindlist(out)
pooled[model=="poisson",percent:=100*(exp(estimate)-1)]
fwrite(pooled,"long_pooled.csv")
fwrite(rbindlist(events),"long_event.csv")
fwrite(rbindlist(tests),"long_pretrends.csv")
d=panel(p)
counts=d[,.(units=sum(y),projects=sum(projects)),by=.(ring,period)][order(ring,period)]
fwrite(counts,"long_counts.csv")
# Units per square mile of eligible zoning-polygon land per year, by policy era.
land=fread("areas.csv")[,.(sqmi=sum(polygon_sqmi)),by=ring]
era=function(t) fcase(t<=2012,"1 pre-2013 (2010-12)",t<=2014,"2 ring 1 only (2013-14)",t<=clean_end,"3 rings 1-2 (2015-21)",default="4 all, after CCO (2022-24)")
rates=merge(counts[,.(units=sum(units),years=.N),by=.(ring,era=era(period))],land,by="ring")
rates[,per_sqmi_year:=units/years/sqmi]
rates[,ratio_to_ring3:=per_sqmi_year/per_sqmi_year[ring==3],by=era]
fwrite(rates[order(era,ring)],"long_rates.csv")
print(rates[order(era,ring)])
print(pooled[,.(variant,model,contrast,estimate=round(estimate,3),se=round(se,3),percent=round(percent))])
print(rbindlist(tests))
print(dcast(d[,.(units=sum(y)),by=.(ring,period)],period~ring,value.var="units"))
