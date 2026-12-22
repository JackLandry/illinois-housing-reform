# estimate.R -- step 4: drops duplicate and repeat-site permits, then fits the fixest models; writes cache/clean.csv.
library(data.table)
library(fixest)
p=fread("cache/sample.csv")
print(p[year(date)>=2024,.(all_official=sum(residential_unit_change)),by=year(date)])
p=p[units>0]
p[,stage:=grepl("FOUNDATION|CAISSON|REVISION|SUPERSTRUCTURE",toupper(work_description))]
p[,repeat_site:=date-shift(date)<=540 & (stage|shift(stage)|units==shift(units)),by=addr]
p[,keep:=!(duplicate %in% TRUE | repeat_site %in% TRUE)]
fwrite(p,"cache/clean.csv")
print(p[year(date)>=2024,.(official=sum(residential_unit_change),parsed=sum(units),clean=sum(units[keep])),by=year(date)])
fwrite(p[,.(projects=sum(keep),units=sum(units[keep]),excluded=sum(!keep)),by=.(year=year(date),ring,class)][order(year,ring,class)],"annual.csv")
run=function(k,variant){
 a=if(k==1) as.IDate("2013-09-11") else as.IDate("2015-09-24")
 end=if(k==1) as.IDate("2015-09-24") else as.IDate("2018-07-01")
 x=copy(p[date>=as.IDate("2010-12-16") & date<end])
 if(variant=="distance_only") x[,ring:=1L+(dist>600)+(dist>1320)]
 if(variant=="exact_duplicates") x=x[!duplicate%in%TRUE] else x=x[keep==TRUE]
 x=x[ring %in% k:(k+1)]
 width=if(variant=="quarterly") 365.25/4 else 365.25
 x[,period:=floor(as.numeric(date-a)/width)]
 bins=floor(as.numeric(c(as.IDate("2010-12-16"),end-1)-a)/width)
 times=bins[1]:bins[2]
 if(variant=="full_years"){
   times=times[times*width>=as.numeric(as.IDate("2010-12-16")-a) & (times+1)*width<=as.numeric(end-a)]
 }else{
   # Combine short boundary fragments with the adjacent same-policy period.
   if(as.numeric(end-a)-max(times)*width<width/2) times=head(times,-1)
   if((min(times)+1)*width-as.numeric(as.IDate("2010-12-16")-a)<width/2) times=tail(times,-1)
   x[,period:=pmin(max(times),pmax(min(times),period))]
 }
 districts=sort(unique(p$district))
 if(variant=="exclude_central") districts=setdiff(districts,"Central")
 panel=CJ(district=districts,period=times,ring=k:(k+1))
 panel[, ':='(treated=as.integer(ring==k),post=as.integer(period>=0))]
 rbindlist(lapply(1:4,function(j){
   cls=c("both","both","density","parking")[j]
   counts=x[cls=="both"|class==cls,.(y=sum(units)),by=.(district,period,ring)]
   d=merge(panel,counts,all.x=TRUE)
   d[is.na(y),y:=0]
   f=if(j==1) y~treated+treated:post|district+period else y~treated+treated:post|district[period]+period
   fit=feols(f,d,vcov="hetero")
   b=coef(fit)[["treated:post"]]
   stopifnot(abs(b-d[,sum(y*(2*treated-1)*(2*post-1)/.N),by=.(treated,post)][,sum(V1)])<1e-5)
   data.table(variant,model=j+4*(k-1),cls,n=nrow(d),units=sum(d$y),estimate=b,robust_se=se(fit)[["treated:post"]],district_se=se(fit,vcov=~district)[["treated:post"]])
 }))
}
results=rbindlist(lapply(c("main","quarterly","full_years","distance_only","exclude_central","exact_duplicates"),function(v)rbind(run(1,v),run(2,v))))
results[,published:=c(.329,.329,-.923,1.252,27.719,24.894,6.46,18.434)[model]]
fwrite(results,"estimates.csv")
print(results[model%in%c(2,3,6,7)])
