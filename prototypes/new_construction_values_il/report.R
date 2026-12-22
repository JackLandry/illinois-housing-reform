# report.R -- sourced by run.R; writes the published regional summary (no parcel- or sale-level data).
# Sourced by run.R. Publish regional aggregates only.
money <- scales::label_dollar(accuracy=1)
num <- scales::label_comma(accuracy=1)
headers <- function(labels) c(paste0("| ",paste(labels,collapse=" | ")," |"),
                              paste0("|---|",str_dup("---:|",length(labels)-1)))
comp <- rentals |> select(region,proxy) |>
  left_join(filter(cc,cohort=="All") |> select(region,per_unit),by="region") |>
  left_join(filter(cc,cohort=="Residential proxy") |> select(region,clean=per_unit),by="region")
save_table(comp,"comparison")
writeLines(c("# Recent Illinois construction values", "",
  "All amounts are approximate December 2024 dollars. The regional estimates describe different samples. No policy model uses these results yet.", "",
  "## Regional comparison", "",
  "Start with Census rent estimates for geographic comparisons and use the Cook County assessments as an independent check. The suburban reassessment covers only a subset of the suburbs. Blank cells indicate no comparable assessment sample.", "",
  headers(c("Region","Rent-based proxy","All recent assessments","Residential proxy assessments")),
  with(comp,sprintf("| %s | %s | %s | %s |",region,money(proxy),coalesce(money(per_unit),"—"),coalesce(money(clean),"—"))), "",
  "## Apartments", "",
  "Use the recent renter sample to compare regions. The income calculation uses the same capitalization and tax assumptions everywhere so the regional differences come from rent. The last column shows how much the valuation assumptions matter. It is a scenario range.", "",
  headers(c("Region","Survey records","Mean monthly contract rent","Standard error","Mean excluding allocated rent or vintage","Value per unit","Value sensitivity")),
  with(rentals,sprintf("| %s | %s | %s | %s | %s | %s | %s to %s |",region,num(n),money(mean),money(se),money(reported),money(proxy),money(low),money(high))), "",
  "The survey pools 2022–24 occupied rentals built since 2020. Small-building samples are particularly sparse. Use the detailed size results as diagnostics.", "",
  headers(c("Region","Building size","Records","Mean rent","Thin sample")),
  with(survey(apartments,c("region","size")),sprintf("| %s | %s | %s | %s | %s |",region,size,n,money(mean),ifelse(thin,"Yes","No"))),"",
  "## Cook County assessment check", "",
  "Buildings with at least seven units completed in 2020 or later, assessed after the reported year of construction. Chicago uses the 2024 reassessment. The 2023 suburban sample covers only part of suburban Cook. All includes the groups below it. The priority for overlapping flags is special, partial, then mixed use.", "",
  headers(c("Region","Sample","Buildings","Units","Unit-weighted value","Unit-weighted cap rate","Largest building share")),
  with(arrange(cc,region,cohort),sprintf("| %s | %s | %s | %s | %s | %.2f%% | %.1f%% |",region,cohort,num(buildings),num(units),money(per_unit),cap_pct,largest_pct)), "",
  "Mixed-use valuations can include commercial space. The residential proxy excludes identified mixed-use, special and potentially partial records. It cannot rule out unreported nonresidential income or incomplete lease-up.", "",
  permit_note, "",
  "## Later sales of recent Cook County apartment buildings", "",
  "This check starts from assessed buildings with a reported construction year of 2018 or later and looks for any later arm's-length sale on any of their parcels, through the latest 2026 filing downloaded. It uses the first usable sale of each building. Apartment use means the deed reports more than six apartments. All uses adds deeds filed as commercial, retail, office or other, whose prices may include shops or other space. Medians are withheld below ten buildings.", "",
  headers(c("Region","Sample","Buildings","Units","Unit-weighted price","Median building price per unit","Middle half of buildings","Largest building share")),
  with(bs,sprintf("| %s | %s | %s | %s | %s | %s | %s | %.1f%% |",region,sample,num(buildings),num(units),money(per_unit),
    coalesce(money(median),"—"),ifelse(is.na(p25),"—",paste(money(p25),"to",money(p75))),largest_pct)), "",
  sprintf("Resampling the Chicago buildings gives a 95%% interval for the unit-weighted price of %s to %s for apartment use, %s to %s for apartment use built since 2020, and %s to %s for all uses. These intervals cover which buildings happened to sell. They do not cover selection, reporting errors or included commercial space.",
    money(boot$apartment[1]),money(boot$apartment[2]),money(boot$recent[1]),money(boot$recent[2]),money(boot$all[1]),money(boot$all[2])), "",
  sprintf("For %d Chicago apartment-use sales with a usable 2024 assessment, total prices are %.2f times total assessed value. The median building's ratio is %.2f. The gap between the two means smaller buildings sell much further above their assessments than large ones.",match_stats$n,match_stats$aggregate,match_stats$ratio), "",
  headers(c("Screen (cumulative)","Apartment-use deeds","Buildings","Other-use deeds","Buildings")),
  with(read_csv(file.path(out,"building_sale_filters.csv"),show_col_types=FALSE),sprintf("| %s | %s | %s | %s | %s |",
    c("Any deed on a recent building's parcel since 2019","Positive price","Arm's length","After the construction year","Covers the whole building","Plausible units and price"),
    sales_Apartment,buildings_Apartment,`sales_Other commercial`,`buildings_Other commercial`)), "",
  "## Homes sold individually", "",
  "Illinois filings identify a broad residence category (B) that can include condos, townhomes and duplexes. The Cook house subset requires an assessor single-family match. Owner estimates use separate Census reports for attached and detached one-unit homes.", "",
  headers(c("Region","Sample","Sales","25th percentile","Median","75th percentile")),
  with(h,sprintf("| %s | %s | %s | %s | %s | %s |",region,group,num(filings),money(p25),money(median),money(p75))), "",
  headers(c("Region","Owner records","Median owner estimate","Mean owner estimate","Standard error of mean")),
  with(owner,sprintf("| %s | %s | %s | %s | %s |",region,n,money(median),money(mean),money(se))), "",
  "## Coverage of new-construction transfers", "",
  headers(c("Current use","Records","Positive consideration","Retained")),
  with(audit |> summarise(across(c(records,positive,kept),sum),.by=type) |> arrange(type),
    sprintf("| %s | %s | %s | %s |",c("B · Residence","D · Up to six apartments","E · Over six apartments"),num(records),num(positive),num(kept))), "",
  "The new-construction flag misses most apartment sales because developers often lease a building before selling it. The later-sales check above does not rely on the flag. See [methods, source review and limitations](../README.md)."),file.path(out,"summary.md"))
