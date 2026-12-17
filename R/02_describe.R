# ============================================================================
# 02_describe.R
# Survey-weighted descriptive statistics:
#   - Table 1: characteristics of US adults by sleep-duration category
#   - Weighted hypertension prevalence overall, by sleep category and by sex
# Run from the repository root:   Rscript R/02_describe.R
# ============================================================================

suppressPackageStartupMessages({
  library(survey)
  library(dplyr)
})

table_dir <- file.path("outputs", "tables")
dir.create(table_dir, showWarnings = FALSE, recursive = TRUE)

analytic <- readRDS(file.path("data", "nhanes_2017_2018_analytic.rds"))

# NHANES 2017-2018 is a stratified, cluster-sampled, unequal-probability sample:
#   strata = SDMVSTRA, PSUs = SDMVPSU, weights = WTMEC2YR (MEC exam weight)
des <- svydesign(ids = ~psu, strata = ~strata, weights = ~weight,
                 nest = TRUE, data = analytic)

grp       <- levels(analytic$sleep_cat)                       # model / display reference first
show_grp  <- c("Short (<7 h)", "Reference (7-<9 h)", "Long (9+ h)") # natural order for tables
z975      <- qnorm(0.975)

fmt_p <- function(p) {
  if (length(p) == 0 || is.na(p)) return("—")
  if (p < 0.001) "<0.001" else sprintf("%.3f", p)
}

# ---------------------------------------------------------------------------
# Helper functions: weighted means and proportions, overall and by sleep group
# ---------------------------------------------------------------------------
mean_by <- function(var) {
  f <- as.formula(paste0("~", var))
  b <- svyby(f, ~sleep_cat, design = des, FUN = svymean, na.rm = TRUE)
  o <- svymean(f, design = des, na.rm = TRUE)
  list(overall = as.numeric(coef(o)), overall_se = as.numeric(SE(o)),
       by = setNames(as.numeric(b[[2]]), as.character(b$sleep_cat)),
       by_se = setNames(as.numeric(b[[3]]), as.character(b$sleep_cat)))
}

prop_by <- function(var, lvl) {
  des2 <- des
  des2$variables$.y <- as.numeric(analytic[[var]] == lvl)
  b <- svyby(~.y, ~sleep_cat, design = des2, FUN = svymean, na.rm = TRUE)
  o <- svymean(~.y, design = des2, na.rm = TRUE)
  list(overall = as.numeric(coef(o)), overall_se = as.numeric(SE(o)),
       by = setNames(as.numeric(b$.y), as.character(b$sleep_cat)),
       by_se = setNames(as.numeric(b$se), as.character(b$sleep_cat)))
}

# Survey-adjusted test of any difference across the three sleep categories
p_num <- function(var) {
  fit <- svyglm(as.formula(paste0(var, " ~ sleep_cat")), design = des)
  round(as.numeric(regTermTest(fit, ~sleep_cat)$p)[1], 4)
}
p_cat <- function(var) {
  s <- svychisq(as.formula(paste0("~", var, " + sleep_cat")),
                design = des, statistic = "adjWald")
  round(as.numeric(s$p.value)[1], 4)
}

# ---------------------------------------------------------------------------
# Build Table 1 row by row
# ---------------------------------------------------------------------------
rows <- list()

add_row <- function(label, overall = "", short = "", ref = "", long = "", p = "") {
  rows[[length(rows) + 1]] <<- data.frame(
    Characteristic = label, Overall = overall,
    `Short (<7 h)` = short, `Reference (7-<9 h)` = ref, `Long (9+ h)` = long,
    `P value` = p, check.names = FALSE, stringsAsFactors = FALSE
  )
}

block_row <- function(label, p = "") add_row(label, p = p)

mean_row <- function(label, var, digits = 1, p = NULL, dash = FALSE) {
  r  <- mean_by(var)
  fs <- function(m, s) sprintf(paste0("%.", digits, "f (%.", digits, "f)"), m, s)
  if (is.null(p)) p <- fmt_p(p_num(var))
  if (dash) p <- "—"
  add_row(label,
          fs(r$overall, r$overall_se),
          fs(r$by[["Short (<7 h)"]], r$by_se[["Short (<7 h)"]]),
          fs(r$by[["Reference (7-<9 h)"]], r$by_se[["Reference (7-<9 h)"]]),
          fs(r$by[["Long (9+ h)"]], r$by_se[["Long (9+ h)"]]),
          p)
}

pct_row <- function(label, var, lvl, p = "") {
  r <- prop_by(var, lvl)
  fs <- function(m) sprintf("%.1f", 100 * m)
  add_row(label, fs(r$overall),
          fs(r$by[["Short (<7 h)"]]),
          fs(r$by[["Reference (7-<9 h)"]]),
          fs(r$by[["Long (9+ h)"]]),
          p)
}

# --- Participants -----------------------------------------------------------
n_tab <- table(analytic$sleep_cat)
add_row("Participants, n (unweighted)",
        format(nrow(analytic), big.mark = ","),
        format(as.integer(n_tab[["Short (<7 h)"]]), big.mark = ","),
        format(as.integer(n_tab[["Reference (7-<9 h)"]]), big.mark = ","),
        format(as.integer(n_tab[["Long (9+ h)"]]), big.mark = ","),
        "")

# --- Continuous variables -----------------------------------------------------
mean_row("Age, years", "age")
mean_row("BMI, kg/m2", "bmi")
mean_row("Total cholesterol, mg/dL", "total_chol")
mean_row("HDL cholesterol, mg/dL", "hdl")
mean_row("Systolic blood pressure, mmHg", "sbp")
mean_row("Diastolic blood pressure, mmHg", "dbp")
mean_row("Sleep duration, hours", "sleep_hours", dash = TRUE)

# --- Categorical variables ----------------------------------------------------
block_row("Sex, %", fmt_p(p_cat("sex")))
pct_row("  Male", "sex", "Male"); pct_row("  Female", "sex", "Female")

block_row("Race and ethnicity, %", fmt_p(p_cat("race_eth")))
for (l in levels(analytic$race_eth)) pct_row(paste0("  ", l), "race_eth", l)

block_row("Education, %", fmt_p(p_cat("education")))
for (l in levels(analytic$education)) pct_row(paste0("  ", l), "education", l)

block_row("BMI category, %", fmt_p(p_cat("bmi_cat")))
for (l in levels(analytic$bmi_cat)) pct_row(paste0("  ", l), "bmi_cat", l)

block_row("Diabetes, %", fmt_p(p_cat("diabetes")))
pct_row("  Yes", "diabetes", "Yes")

block_row("Smoking status, %", fmt_p(p_cat("smoking")))
for (l in levels(analytic$smoking)) pct_row(paste0("  ", l), "smoking", l)

# --- Hypertension prevalence with 95% CI --------------------------------------
r <- prop_by("hypertension", 1)
ci_chr <- function(m, s) {
  sprintf("%.1f (%.1f-%.1f)", 100 * m, 100 * (m - z975 * s), 100 * (m + z975 * s))
}
add_row("Hypertension, % (95% CI)",
        ci_chr(r$overall, r$overall_se),
        ci_chr(r$by[["Short (<7 h)"]], r$by_se[["Short (<7 h)"]]),
        ci_chr(r$by[["Reference (7-<9 h)"]], r$by_se[["Reference (7-<9 h)"]]),
        ci_chr(r$by[["Long (9+ h)"]], r$by_se[["Long (9+ h)"]]),
        fmt_p(p_cat("hypertension")))

tab1 <- do.call(rbind, rows)
write.csv(tab1, file.path(table_dir, "table1_weighted_characteristics.csv"),
          row.names = FALSE, fileEncoding = "UTF-8")
cat("\n===== Table 1 (survey-weighted characteristics by sleep duration) =====\n")
print(tab1, row.names = FALSE)

# ---------------------------------------------------------------------------
# Tidy prevalence estimates (used by R/04_figures.R)
# ---------------------------------------------------------------------------
mk_prev <- function(stratifier, stratum, sleep_cat, n, est, se) {
  data.frame(stratifier, stratum, sleep_cat, n,
             prev_pct = 100 * est, se_pct = 100 * se,
             ci_low  = 100 * (est - z975 * se),
             ci_high = 100 * (est + z975 * se),
             stringsAsFactors = FALSE)
}

# Overall
o <- svymean(~hypertension, des)
p_all <- mk_prev("Overall", "All", "All", nrow(analytic),
                 as.numeric(coef(o)), as.numeric(SE(o)))

# Overall by sleep category
b <- svyby(~hypertension, ~sleep_cat, des, svymean)
n_sleep <- as.data.frame(table(sleep_cat = analytic$sleep_cat), stringsAsFactors = FALSE)
names(n_sleep) <- c("sleep_cat", "n")
p_sleep <- mk_prev("Overall", "All", as.character(b$sleep_cat),
                   n_sleep$n[match(as.character(b$sleep_cat), n_sleep$sleep_cat)],
                   b$hypertension, b$se)

# By sex
bs <- svyby(~hypertension, ~sex, des, svymean)
n_sex <- as.data.frame(table(sex = analytic$sex), stringsAsFactors = FALSE)
names(n_sex) <- c("stratum", "n")
p_sex <- mk_prev("Sex", as.character(bs$sex), "All",
                 n_sex$n[match(as.character(bs$sex), n_sex$stratum)],
                 bs$hypertension, bs$se)

# Sex x sleep category
bxs <- svyby(~hypertension, ~sex + sleep_cat, des, svymean)
n_xs <- as.data.frame(table(sex = analytic$sex, sleep_cat = analytic$sleep_cat),
                      stringsAsFactors = FALSE)
names(n_xs) <- c("stratum", "sleep_cat", "n")
key <- paste(bxs$sex, bxs$sleep_cat)
p_xs <- mk_prev("Sex", as.character(bxs$sex), as.character(bxs$sleep_cat),
                n_xs$n[match(key, paste(n_xs$stratum, n_xs$sleep_cat))],
                bxs$hypertension, bxs$se)

prev <- rbind(p_all, p_sleep, p_sex, p_xs)
write.csv(prev, file.path(table_dir, "prevalence_estimates.csv"), row.names = FALSE)

cat("\n===== Weighted hypertension prevalence (%) =====\n")
print(prev[, c("stratifier", "stratum", "sleep_cat", "n", "prev_pct", "ci_low", "ci_high")],
      row.names = FALSE, digits = 1)