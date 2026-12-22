# EXPLORATORY / ILLUSTRATIVE — outside the canonical rebuild; supports linked research notes.
# Purpose: Prepare and spatially match Chicago lot, transaction and development inputs for the profitability screen.
# Inputs (observed/estimated/assumed): Observed source tables; geographic matching, sample rules and cost inputs are processing/model choices.
# Outputs: Prepared profitability input CSVs.
# Pipeline position: no automatic rebuild stage; run manually to reproduce the linked exploratory analysis.
# Documentation: profitability/README.md; see prototypes/missing_middle/README.md for dependencies and order.
# Run from repository root: Rscript prototypes/missing_middle/profitability/prepare.R

# No address-level results leave the local cache.
suppressPackageStartupMessages({library(data.table);library(DBI);library(RSQLite)})
setDTthreads(4)
cache <- "data/cache/middle_profit"
dir.create(cache,showWarnings=FALSE,recursive=TRUE)
con <- dbConnect(SQLite(),"data/raw/cook_assessor/ptaxsim.db",flags=SQLITE_RO)
dbExecute(con,"pragma temp_store=memory")
vals <- as.data.table(dbGetQuery(con,"select substr(pin,1,10) as pin10,sum(av_clerk)*10 as assessed
 from pin where year=2020 and substr(tax_code_num,1,2) in ('70','71','72','73','74','75','76','77')
 group by substr(pin,1,10)"))
blocks <- fread("data/cache/il_middle_blocks.csv",select=c("GEOID20","place_key","INTPTLAT20","INTPTLON20"),
                colClasses="character")[place_key=="14000",.(block=GEOID20,lat=as.numeric(INTPTLAT20),lon=as.numeric(INTPTLON20))]
x <- merge(as.data.table(readRDS("data/cache/tod_il/chicago_lots.rds")),blocks,by="block")
x <- merge(x,vals,by="pin10",all.x=TRUE)
stopifnot(!anyDuplicated(x$pin10))
fwrite(x,file.path(cache,"lots.csv"))
cat(nrow(x),"city lots\n")
# Only price observations recorded before the 2024-25 permit test.
files <- list.files("data/raw/new_construction_values_il",
                    "^(sales202[123]|resale202[123]q[1-4])\\.csv$",full.names=TRUE)
stopifnot(length(files)==15)
sales <- rbindlist(lapply(files, function(f) {
  d <- fread(f,colClasses="character",showProgress=FALSE)
  flags <- grep("^line_10",names(d),value=TRUE)
  d <- d[line_1_county=="Cook" & line_8_current_use=="B" & line_2_total_parcels=="1" &
         line_9_major_remodeling!="true" & !(`_203_a_line_8_fair_reflection` %in% "false")]
  d <- d[!Reduce("|",lapply(d[,..flags], function(v) v %in% "true"))]
  d[,.(id=declaration_id,pin=gsub("[^0-9]","",line_1_primary_pin),
       price=as.numeric(line_13_net_consideration),new=line_9_new_construction=="true",
       year=as.integer(substr(date_recorded,1,4)))]
}))
sales <- unique(sales,by="id")[nchar(pin)==14 & price>0 & year %in% 2021:2023]
sales[,pin10:=substr(pin,1,10)]
sales[,real:=price*315.605/c(278.802,296.797,306.746)[year-2020]]
fresh <- as.data.table(dbGetQuery(con,"
WITH condos AS (SELECT substr(pin,1,10) AS pin10, count(*) AS n
 FROM pin WHERE class=299 AND year=2023 AND substr(tax_code_num,1,2) IN ('70','71','72','73','74','75','76','77')
 GROUP BY substr(pin,1,10) HAVING count(*) BETWEEN 2 AND 6)
SELECT c.pin10,c.n,g.longitude AS lon,g.latitude AS lat FROM condos c
JOIN pin_geometry_raw g ON c.pin10=g.pin10 WHERE 2023 BETWEEN g.start_year AND g.end_year"))
fresh <- fresh[!pin10 %in% x[use=="condo",pin10]]
cs <- merge(sales[substr(pin,11,14)!="0000"],fresh,by="pin10")
print(cs[,.(n=.N,price=median(real)),by=n])
fwrite(cs,file.path(cache,"recent_condos.csv"))
dbDisconnect(con)
sales <- merge(sales,x[,.(pin10,block,lat,lon,use,assessed,tract)],by="pin10")
print(sales[,.(n=.N,median=median(real)),by=.(new,use)][order(-n)][1:16])
fwrite(sales,file.path(cache,"sales.csv"))
# Match newly sold houses to assessor use and size. Do not use post-period
# characteristics for candidate lots. They identify historical comparables only.
chars <- fread(Sys.glob("data/raw/cook_assessor/cook_residential*.csv"),
               select=c("pin","char_use","char_yrblt","char_bldg_sf"),colClasses=c(pin="character"))
houses <- merge(sales[new==TRUE],unique(chars[char_use=="Single-Family"],by="pin"),by="pin")
houses <- houses[char_yrblt>=2019 & char_yrblt<=year & between(char_bldg_sf,800,6000)]
cat(nrow(houses),"new house comparables\n")
# Block centroids are sufficient for neighbourhood pricing. Never use a sale
# from the block being scored. Take one median per comparable block.
q <- x[use %in% c("single-family","vacant") & zone_group %in% c("RS","RT","RM") &
         allowed>=1 & lot_sf>=500 & assessed>0]
points <- unique(q[,.(block,lat,lon)])
xy <- function(d) cbind(d$lon*83,d$lat*111)
nearby <- function(d,k=12) {
  b <- d[is.finite(v) & v>0,.(v=median(v)),by=.(block,lat,lon)]
  stopifnot(nrow(b)>k)
  kn <- FNN::get.knnx(xy(b),xy(points),k=k+1)
  i <- kn$nn.index
  drop <- as.integer(b$block[i[,1]]==points$block)
  take <- cbind(seq_len(nrow(points)),drop+k)
  idx <- i[,1:k]
  idx[drop==1,1] <- i[drop==1,k+1]
  stopifnot(!any(b$block[idx]==points$block))
  list(price=apply(matrix(b$v[idx],ncol=k),1,median),km=kn$nn.dist[take])
}
res <- sales[new==FALSE & use=="single-family" & assessed>0]
h <- nearby(houses[,.(block,lat,lon,v=real/char_bldg_sf)],6)
a <- nearby(res[,.(block,lat,lon,v=real/assessed)])
cnd <- nearby(sales[new==FALSE & use=="condo",.(block,lat,lon,v=real)])
points[,`:=`(house_psf=h$price,house_km=h$km,adj=a$price,adj_km=a$km,condo=cnd$price,condo_km=cnd$km)]
print(summary(points[,.(house_psf,house_km,adj,adj_km,condo,condo_km)]))
fwrite(merge(q,points,by=c("block","lat","lon")),file.path(cache,"candidates.csv"))
