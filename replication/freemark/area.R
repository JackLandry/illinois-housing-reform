# area.R -- step 3: computes eligible land area inside distance rings (600/1200/1320/2640) of the transit layer.
# Run after build.R in the same R session.
masks=lapply(c(600,1200,1320,2640),function(d) st_union(st_buffer(foot,d)))
front=st_union(st_buffer(st_geometry(ped),40))
expanded=function(i,j) st_union(masks[[i]],st_intersection(masks[[j]],front))
limits=list(expanded(1,2),expanded(3,4),masks[[4]])
z$class=ifelse(grepl("^[BCD].*-3$",z$ZONE_CLASS),"density","parking")
area=sapply(limits,function(limit){
 clipped=suppressWarnings(st_intersection(z["class"],limit))
 tapply(as.numeric(st_area(clipped))/5280^2,clipped$class,sum)
})
area[,2:3]=area[,2:3]-area[,1:2]
fwrite(data.table(class=rep(rownames(area),3),ring=rep(1:3,each=2),polygon_sqmi=c(area),
 published_parcel_sqmi=c(.53,4.51,.53,4.75,.61,8.20)),"areas.csv")

# District check against Table 2. Published values are parcel square miles; ours are
# zoning-polygon square miles, which include alleys and other land outside tax lots.
zd=suppressWarnings(st_intersection(z["class"],areas["district"]))
by=rbindlist(lapply(1:3,function(k){c=suppressWarnings(st_intersection(zd,limits[[k]]))
 data.table(st_drop_geometry(c),a=as.numeric(st_area(c))/5280^2)[,.(polygon_sqmi=sum(a)),by=.(district,class)][,ring:=k]}))
by=dcast(by,district+class~ring,value.var="polygon_sqmi",fill=0)
by[,`:=`(`3`=`3`-`2`,`2`=`2`-`1`)]
by=melt(by,id.vars=c("district","class"),variable.name="ring",value.name="polygon_sqmi")
by[,ring:=as.integer(as.character(ring))]
pub=fread(text="district,d1,d2,d3,p1,p2,p3,total
Bronzeville,.11,.10,.10,.20,.36,.85,8.55
Calumet,0,0,.01,.20,.37,1.03,26.18
Central,.04,.04,.04,1.55,.58,.47,6.99
FarSW,0,0,0,.08,.08,.09,6.32
Lincoln,.05,.06,.04,.15,.21,.19,6.60
Midway,.01,0,.01,.18,.23,.55,15.99
Milwaukee,.04,.02,.03,.20,.31,.44,6.59
NearWest,.05,.15,.18,.13,.14,.24,3.99
NorthCentral,.01,.01,.01,.18,.19,.26,12.45
Lakefront,.14,.06,.01,.11,.19,.17,4.39
Northwest,.01,.01,.01,.30,.34,.59,28.39
Pilsen,.01,0,.04,.10,.19,.25,5.46
Stockyards,0,0,0,.05,.13,.38,8.19
Stony,.04,.01,.04,.47,.54,.68,12.81
South,0,.02,0,.28,.30,.82,12.80
West,.03,.04,.08,.30,.59,1.13,11.87")
pl=melt(pub[,-"total"],id.vars="district",value.name="published_parcel_sqmi")
pl[,`:=`(class=ifelse(substr(variable,1,1)=="d","density","parking"),ring=as.integer(substr(variable,2,2)),variable=NULL)]
by=merge(by,pl,by=c("district","class","ring"),all=TRUE)
tot=data.table(district=areas$district,a=as.numeric(st_area(areas))/5280^2)[,.(district_polygon_sqmi=sum(a)),by=district]
by=merge(by,merge(tot,pub[,.(district,district_published_sqmi=total)]),by="district")
fwrite(by[order(district,class,ring)],"areas_by_district.csv")
