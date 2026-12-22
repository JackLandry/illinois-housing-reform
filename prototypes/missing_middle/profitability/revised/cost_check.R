# EXPLORATORY / ILLUSTRATIVE — outside the canonical rebuild; supports linked research notes.
# Purpose: Check modeled development costs against observed project costs.
# Inputs (observed/estimated/assumed): Observed project costs and estimated cost-curve predictions; scoring groups are analysis choices.
# Outputs: Cost-check and validation CSVs.
# Pipeline position: no automatic rebuild stage; run manually to reproduce the linked exploratory analysis.
# Documentation: profitability/revised/README.md; see prototypes/missing_middle/README.md for dependencies and order.
# Run from repository root: Rscript prototypes/missing_middle/profitability/revised/cost_check.R

# The later cost reports are used only to assess the earlier cost curve.
suppressPackageStartupMessages(library(data.table))
out <- "prototypes/missing_middle/profitability/revised/"
d <- fread("prototypes/tod_il/output/chicago_projects_2021_2025.csv",
           colClasses=c(permit="character"))[year>=2024 & between(units,1,6)]
p <- fread("data/raw/tod_cook/permit_sites.csv",colClasses=c(permit_="character"))
raw <- as.data.table(jsonlite::fromJSON("data/raw/chicago_permits/new_construction_2017_2026.json"))
raw[,mixed:=grepl("MIXED[ -]?USE|COMMERCIAL|RETAIL|STORE[ -]?FRONT|OFFICE SPACE|FOUNDATION ONLY|CAISSON",toupper(work_description))]
d <- merge(d,merge(p,raw[mixed==FALSE,.(permit_)],by="permit_"),by.x="permit",by.y="permit_")
d[,actual:=reported_cost/units*ifelse(year==2025,315.605/324.054,1)]
d <- merge(d[between(actual,50000,1000000)],fread(paste0(out,"cost_curve.csv")),by="units")
stopifnot(!anyDuplicated(d$permit))
score <- function(x) x[,.(projects=.N,actual_median=median(actual),
       old_mae=mean(abs(original-actual)),curve_mae=mean(abs(curve-actual)),raw_mae=mean(abs(median-actual)))]
r <- rbindlist(list(d[,score(.SD),by=units],cbind(units="all",score(d)),cbind(units="multi",score(d[units>1]))))
print(r)
fwrite(r,paste0(out,"cost_validation.csv"))
