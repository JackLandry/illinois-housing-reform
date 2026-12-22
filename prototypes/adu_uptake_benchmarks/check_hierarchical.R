# Run from the repository root after both hierarchical reports.
source("prototypes/adu_uptake_benchmarks/hierarchical_common.R")
read_results <- function(name) read_csv(file.path(out,name),show_col_types=FALSE)
results <- read_results("hierarchical_estimates.csv")
ref <- filter(results,model==paste(main_label,"| value unclipped"))
spec_a <- filter(read_results("hierarchical_covariates.csv"),startsWith(model,"A."))
fit <- fit_hier(main_data)
fresh <- illinois(fit,main_label)
cols <- c("permits_average_state","p05_state_draw","p95_state_draw","value_slope")
stopifnot(nrow(ref)==1,nrow(spec_a)==1,
          isTRUE(all.equal(ref[cols],spec_a[cols],check.attributes=FALSE)),
          isTRUE(all.equal(ref[cols],fresh[cols],check.attributes=FALSE)))
# Apply the same state effects to production and the existing-law deduction.
ramp <- c(exp(coef(fit$m)[c("first","second")]),1,1,1)
scenario <- function(state_code=NULL) {
  score <- function(x) exp(lp(fit,mutate(x,state=if(is.null(state_code)) "IL" else state_code,phase=3),
                              known=!is.null(state_code)))
  gross <- score(il)
  deduction <- sum(loc$share*pmin(score(loc),loc$baseline*loc$sf_homes_elig))
  tibble(permits=(sum(gross)-deduction)*sum(ramp),
         low_value_gross_share=sum(gross[il$log_value<log(200000)])/sum(gross))
}
stopifnot(isTRUE(all.equal(scenario()$permits,ref$permits_average_state)))
print(ramp)
print(bind_rows(typical=scenario(),California=scenario("CA"),.id="state_effect"),digits=8)
print(main_data |> summarise(states=n_distinct(state),min_value=min(exp(log_value)),
  low_value_events=sum(events[log_value<log(200000)]),
  ca_weighted_event_share=weighted.mean(state=="CA",cap_weights(main_data)*events)))
print(il |> summarise(below_min=weighted.mean(log_value<min(main_data$log_value),sf_homes_elig),
                      below_200k=weighted.mean(log_value<log(200000),sf_homes_elig)))
