# ============================================================================
# run_all.R
# One-command pipeline for the NHANES 2017-2018 sleep / hypertension analysis.
# Run from the repository root:   Rscript R/run_all.R
#   00_download_data.R  download the 9 NHANES XPT files from CDC (skips if present)
#   01_prepare_data.R   merge, derive exposure/outcome/covariates, save dataset
#   02_describe.R       Table 1 + weighted prevalence estimates
#   03_models.R         survey-weighted logistic models + subgroup analyses
#   04_figures.R        three figures (PNG)
# Outputs: outputs/tables/*.csv and outputs/figures/*.png
# ============================================================================

if (!file.exists("data-raw") && !file.exists("R")) {
  stop("Run this script from the repository root (the folder that contains R/).")
}

scripts <- c(
  "R/00_download_data.R",
  "R/01_prepare_data.R",
  "R/02_describe.R",
  "R/03_models.R",
  "R/04_figures.R"
)

for (s in scripts) {
  message("\n>>> Running ", s)
  t0 <- Sys.time()
  source(s, echo = FALSE)
  message(sprintf("<<< Finished %s in %.1f s", s, as.numeric(difftime(Sys.time(), t0, units = "secs"))))
}

message("\nAll done. Tables: outputs/tables/ ; figures: outputs/figures/")