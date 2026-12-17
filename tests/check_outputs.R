# ============================================================================
# tests/check_outputs.R
# Lightweight sanity checks for the generated outputs.
# Run from the repository root:   Rscript tests/check_outputs.R
# ============================================================================

ok <- TRUE
check <- function(desc, cond) {
  passed <- isTRUE(cond)
  cat(sprintf("[%s] %s\n", if (passed) "PASS" else "FAIL", desc))
  if (!passed) ok <<- FALSE
}

## --- Analytic dataset -------------------------------------------------------
dat <- read.csv(file.path("data", "nhanes_2017_2018_analytic.csv"), stringsAsFactors = FALSE)
check("Analytic dataset has 4,963 adults", nrow(dat) == 4963)
check("Exposure has 3 sleep categories", length(unique(dat$sleep_cat)) == 3)
check("Hypertension is coded 0/1 without missing values",
      all(dat$hypertension %in% c(0, 1)))
check("No missing values in model covariates",
      all(stats::complete.cases(dat[, c("age", "sex", "race_eth", "education",
                                        "bmi", "diabetes", "smoking", "weight")])))
check("All survey weights are positive", all(dat$weight > 0))
check("Systolic BP is physiologically plausible", all(dat$sbp >= 60 & dat$sbp <= 260, na.rm = TRUE))

## --- Sample flow ------------------------------------------------------------
flow <- read.csv(file.path("outputs", "tables", "sample_flow.csv"))
check("Sample flow is monotonically decreasing", all(diff(flow$n) <= 0))
check("Final analytic sample size matches flow", flow$n[nrow(flow)] == nrow(dat))

## --- Prevalence estimates ---------------------------------------------------
prev <- read.csv(file.path("outputs", "tables", "prevalence_estimates.csv"))
overall <- prev$prev_pct[prev$stratifier == "Overall" & prev$sleep_cat == "All"]
check("Overall weighted prevalence is between 40% and 65%",
      overall > 40 && overall < 65)
check("All prevalence CIs contain their point estimates",
      all(prev$ci_low < prev$prev_pct & prev$prev_pct < prev$ci_high))

## --- Models -----------------------------------------------------------------
or_tab <- read.csv(file.path("outputs", "tables", "or_table.csv"))
check("Odds ratio table has 6 rows (3 models x 2 sleep contrasts)", nrow(or_tab) == 6)
check("All ORs fall inside their 95% CIs", all(or_tab$low < or_tab$OR & or_tab$OR < or_tab$high))
check("No OR is exactly 1 (model fitted, not empty)", all(abs(or_tab$OR - 1) > 1e-6))

sub <- read.csv(file.path("outputs", "tables", "subgroup_or.csv"))
check("Subgroup table has 10 rows (5 strata x 2 contrasts)", nrow(sub) == 10)
check("Subgroup OR CIs are valid",
      all(sub$low < sub$OR & sub$OR < sub$high, na.rm = TRUE))
check("All subgroup CIs are expressed on the OR scale (positive)", all(sub$low > 0))

inter <- read.csv(file.path("outputs", "tables", "interaction_tests.csv"))
check("Interaction p-values are probabilities", all(inter$p_interaction >= 0 & inter$p_interaction <= 1))

## --- Figures ----------------------------------------------------------------
figs <- c("fig1_prevalence_by_sleep.png", "fig2_forest_or.png", "fig3_subgroup_forest.png")
for (f in figs) {
  p <- file.path("outputs", "figures", f)
  check(paste("Figure exists and is non-trivial:", f), file.exists(p) && file.info(p)$size > 20000)
}

cat(if (ok) "\nAll checks passed.\n" else "\nSome checks FAILED.\n")
if (!ok) quit(status = 1)