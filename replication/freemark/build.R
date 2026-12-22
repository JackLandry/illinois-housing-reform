# build.R -- step 2: cleans Chicago building permits (cache/permits.csv) into a unit-count sample (cache/sample.csv).
#   Parses unit counts from permit descriptions; run after fetch.sh. Style: data.table (existing replication code).
library(sf)
library(data.table)
library(stringr)
p=fread("cache/permits.csv")
stopifnot(nrow(p)<100000)
p[,date:=as.IDate(issue_date)]
s=toupper(p$work_description)
s=gsub("([0-9]),([0-9]{3})","\\1\\2",s)
for(i in 1:10) s=gsub(paste0("\\b",toupper(c("one","two","three","four","five","six","seven","eight","nine","ten")[i]),"\\b"),i,s)
m=str_match(s,"\\b([0-9]{1,4})[ .()-]*(?:(?:RESIDENTIAL|RENTAL|NEW|CONDOMINIUM|CONDO|DWELLING|APARTMENT|AFFORDABLE|MARKET RATE)[ -]+){0,2}(?:UNITS?|D[ .]?U|DWELLINGS?|APARTMENTS?|CONDOS?|FLATS?|FAMIL(?:Y|IES)|TOWNHOMES?|TOWNHOUSES?)\\b")
p[,units:=as.integer(m[,2])]
p[is.na(units)&grepl("SINGLE[ -]*FAM|S[ .]?F[ .]?[HRD]\\b",s),units:=1L]
p[,addr:=paste(street_number,street_direction,street_name)]
p[,revision:=grepl("^(SELF.CERT[ :.-]*)?(REVISION|REVISE|ALTERATION|RENOVATION|ADDITION|AMENDMENT)",s)]
print(p[year(date)>=2024,.(official=sum(residential_unit_change),parsed=sum(units,na.rm=T)),by=year(date)])
p=p[!revision & !is.na(latitude)& !is.na(longitude)]
pts=function(x,cols) st_transform(st_as_sf(x,coords=cols,crs=4326),3435)
readmap=function(f) st_transform(read_sf(paste0("cache/",f)),3435)
stations=function(a){
 f=paste0("../../data/raw/gtfs/2026-11-11/",a,"__direct0.zip")
 t=fread(cmd=paste("unzip -p",f,"stops.txt"))
 if(a=="cta") t=t[location_type==1 & !stop_id %in% c(41690,41710)]
 t[,.(stop_lon,stop_lat,stop_name)]
}
rail=pts(rbind(stations("cta"),stations("metra")),c("stop_lon","stop_lat"))
# The ordinances measure from station entrances, which sit along a platform rather
# than at one point. Approximate each station by the track within 300 feet of its
# GTFS point (CTA platforms are roughly 480-600 feet long). This raises the inner
# ring toward Table 2; see README.
gtfs=function(a,f) fread(cmd=paste0("unzip -p ../../data/raw/gtfs/2026-11-11/",a,"__direct0.zip ",f))
track=function(a,type){
 r=gtfs(a,"routes.txt")[route_type==type]
 sh=unique(gtfs(a,"trips.txt")[route_id %in% r$route_id]$shape_id)
 s=gtfs(a,"shapes.txt")[shape_id %in% sh][order(shape_id,shape_pt_sequence)]
 st_transform(st_union(st_sfc(lapply(split(s,s$shape_id),function(d) st_linestring(as.matrix(d[,.(shape_pt_lon,shape_pt_lat)]))),crs=4326)),3435)
}
half_platform=300
foot=st_union(c(st_union(st_geometry(rail)),st_intersection(c(track("cta",1),track("metra",2)),st_union(st_buffer(st_geometry(rail),half_platform)))))
ped=readmap("v6kn-gc9b.geojson")
areas=readmap("areas.geojson")
groups=list(Bronzeville=c(35:39,41),Calumet=c(49:55),Central=c(8,32,33),
 FarSW=71:75,Lincoln=c(6,7),Midway=c(56:58,62:66),Milwaukee=c(22,24),
 NearWest=28,NorthCentral=c(2,4,5,13,14,16,21),Lakefront=c(1,3,77),
 Northwest=c(9:12,15,17:20,76),Pilsen=30:31,Stockyards=c(34,59:61),
 Stony=c(42:48),South=c(40,67:70),West=c(23,25:27,29))
stopifnot(identical(sort(as.integer(unlist(groups))),1:77))
areas$district=rep(names(groups),lengths(groups))[match(areas$area_num_1,unlist(groups))]
z=readmap("Zoning_nov2012.shp")
z=z[grepl("^[BCDM]",z$ZONE_CLASS),]
z=st_make_valid(z)
x=pts(copy(p),c("longitude","latitude"))
near=st_nearest_feature(x,rail)
p[,dist_point:=as.numeric(st_distance(x,rail[near,],by_element=T))]
p[,dist:=as.numeric(st_distance(x,foot))]
p[,pedestrian:=lengths(st_is_within_distance(x,ped,dist=40))>0]
first=function(x) vapply(x,function(i)i[1],integer(1))
p[,district:=areas$district[first(st_intersects(x,areas))]]
p[,zone:=z$ZONE_CLASS[first(st_intersects(x,z))]]
p[,class:=ifelse(grepl("^[BCD].*-3$",zone),"density","parking")]
p[,ring:=fcase(dist<=600 | pedestrian & dist<=1200,1L,dist<=1320 | pedestrian,2L,default=3L)]
p=p[dist<=2640 & !is.na(zone)&!is.na(district)]
setorder(p,addr,date)
# Same address and unit count within four years is treated as a re-issued permit.
p[,duplicate:=date-shift(date)<=1460,by=.(addr,units)]
fwrite(p,"cache/sample.csv")
print(p[units>=100 & date<"2018-07-01",.(permit_,units,addr,desc=substr(work_description,1,60))])
