# ============================================================================
# 03_models.R
# Survey-weighted logistic regression (svyglm, quasibinomial) of hypertension
# on sleep-duration category, adjusted stepwise:
#   Model 1: unadjusted
#   Model 2: + age (per 10 y), sex, race/ethnicity
#   Model 3: + education, BMI (per 5 kg/m2), diabetes, smoking status
# Also: exploratory subgroup analyses (sex, age group) from Model 3, with a
# Wald chi-square test for sleep x subgroup interaction.
# Run from the repository root:   Rscript R/03_models.R
# ============================================================================

suppressPackageStartupMessages({
  library(survey)
  library(dplyr)
})

table_dir <- file.path("outputs", "tables")
dir.create(table_dir, showWarnings = FALSE, recursive = TRUE)

analytic <- readRDS(file.path("data", "nhanes_2017_2018_analytic.rds"))
des <- svydesign(ids = ~psu, strata = ~strata, weights = ~weight,
                 nest = TRUE, data = analytic)
des <- update(des, age10 = age / 10, bmi5 = bmi / 5)

z975 <- qnorm(0.975)

f_m1 <- hypertension ~ sleep_cat
f_m2 <- hypertension ~ sleep_cat + age10 + sex + race_eth
f_m3 <- hypertension ~ sleep_cat + age10 + sex + race_eth +
  education + bmi5 + diabetes + smoking

m1 <- svyglm(f_m1, design = des, family = quasibinomial())
m2 <- svyglm(f_m2, design = des, family = quasibinomial())
m3 <- svyglm(f_m3, design = des, family = quasibinomial())

# ---------------------------------------------------------------------------
# Odds ratios with 95% Wald CIs.  A single NHANES 2-year cycle has 15 design
# degrees of freedom; Model 3 estimates 15 slope parameters, so the residual
# design df is 0 and t-based intervals are undefined.  We therefore use the
# normal approximation (z), which is standard for NHANES with its large sample.
# ---------------------------------------------------------------------------
tidy_sleep <- function(model, model_id, model_label) {
  est <- coef(model)
  se  <- sqrt(diag(vcov(model)))
  idx <- grep("^sleep_cat", names(est))
  data.frame(
    model_id    = model_id,
    model_label = model_label,
    term        = sub("^sleep_cat", "", names(est)[idx]),
    OR   = exp(est[idx]),
    low  = exp(est[idx] - z975 * se[idx]),
    high = exp(est[idx] + z975 * se[idx]),
    p    = 2 * pnorm(-abs(est[idx] / se[idx])),
    stringsAsFactors = FALSE
  )
}

or_tab <- rbind(
  tidy_sleep(m1, "Model 1", "Model 1 (unadjusted)"),
  tidy_sleep(m2, "Model 2", "Model 2 (+ age, sex, race/ethnicity)"),
  tidy_sleep(m3, "Model 3", "Model 3 (fully adjusted)")
)
or_tab$n <- nrow(analytic)

write.csv(or_tab, file.path(table_dir, "or_table.csv"), row.names = FALSE)
cat("\n===== Odds ratios for hypertension by sleep duration (reference: 7-<9 h) =====\n")
print(format(or_tab[, c("model_id", "term", "OR", "low", "high", "p")], digits = 3),
      row.names = FALSE)

# Full coefficient table of the fully adjusted model (for transparency)
est3 <- coef(m3); se3 <- sqrt(diag(vcov(m3)))
full_m3 <- data.frame(
  term = names(est3), OR = exp(est3),
  low  = exp(est3 - z975 * se3), high = exp(est3 + z975 * se3),
  p    = 2 * pnorm(-abs(est3 / se3)),
  row.names = NULL, stringsAsFactors = FALSE
)
write.csv(full_m3, file.path(table_dir, "model3_full_coefficients.csv"), row.names = FALSE)

# ---------------------------------------------------------------------------
# Subgroup analyses from the fully adjusted model
# ---------------------------------------------------------------------------
sleep_terms <- c("Short (<7 h)", "Long (9+ h)")
subgroup_or <- list()

add_sub <- function(mask, label_var, label, formula = f_m3) {
  des_sub <- subset(des, mask)
  fit <- svyglm(formula, design = des_sub, family = quasibinomial())
  est <- coef(fit); se <- sqrt(diag(vcov(fit)))
  for (tm in sleep_terms) {
    nm <- paste0("sleep_cat", tm)
    subgroup_or[[length(subgroup_or) + 1]] <<- data.frame(
      subgroup_var = label_var, subgroup = label, term = tm,
      OR = exp(est[nm]), low = exp(est[nm] - z975 * se[nm]),
      high = exp(est[nm] + z975 * se[nm]),
      p = 2 * pnorm(-abs(est[nm] / se[nm])),
      n = nrow(des_sub$variables), stringsAsFactors = FALSE
    )
  }
}

# Sex is constant within sex strata, so it is dropped from those models
f_m3_nosex <- update(f_m3, . ~ . - sex)
for (lv in c("Female", "Male")) add_sub(analytic$sex == lv, "Sex", lv, f_m3_nosex)
for (lv in c("20-44", "45-64", "65+")) add_sub(analytic$age_cat == lv, "Age group", lv)

subgroup_or <- do.call(rbind, subgroup_or)
write.csv(subgroup_or, file.path(table_dir, "subgroup_or.csv"), row.names = FALSE)

cat("\n===== Subgroup odds ratios (Model 3) =====\n")
print(format(subgroup_or[, c("subgroup_var", "subgroup", "term", "OR", "low", "high", "n")], digits = 3),
      row.names = FALSE)

# ---------------------------------------------------------------------------
# Sleep x subgroup interaction tests (Wald chi-square on the interaction terms)
# ---------------------------------------------------------------------------
interaction_p <- function(var) {
  rhs <- switch(
    var,
    sex = "hypertension ~ sleep_cat * sex + age10 + race_eth + education + bmi5 + diabetes + smoking",
    age_cat = "hypertension ~ sleep_cat * age_cat + sex + race_eth + education + bmi5 + diabetes + smoking"
  )
  fit <- svyglm(as.formula(rhs), design = des, family = quasibinomial())
  b <- coef(fit); V <- vcov(fit)
  idx <- grep(":", names(b))
  bb <- b[idx]; VV <- V[idx, idx, drop = FALSE]
  chi2 <- tryCatch(as.numeric(t(bb) %*% solve(VV) %*% bb),
                   error = function(e) NA_real_)
  data.frame(subgroup_var = var, terms = paste(names(b)[idx], collapse = "; "),
             chi2 = chi2, df = length(idx),
             p_interaction = pchisq(chi2, df = length(idx), lower.tail = FALSE))
}

inter_tab <- do.call(rbind, lapply(c("sex", "age_cat"), interaction_p))
inter_tab$subgroup_var <- c("Sex", "Age group")
write.csv(inter_tab, file.path(table_dir, "interaction_tests.csv"), row.names = FALSE)
cat("\n===== Interaction tests =====\n")
print(format(inter_tab[, c("subgroup_var", "chi2", "df", "p_interaction")], digits = 3),
      row.names = FALSE)