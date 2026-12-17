# ============================================================================
# 01_prepare_data.R
# Reads the NHANES 2017-2018 XPT files, merges them by SEQN, derives the
# exposure (sleep duration), the outcome (hypertension) and covariates,
# records the sample-selection flow and saves the analytic dataset.
# Run from the repository root:   Rscript R/01_prepare_data.R
# ============================================================================

suppressPackageStartupMessages({
  library(dplyr)
})

data_raw_dir <- "data-raw"
data_dir     <- "data"
table_dir    <- file.path("outputs", "tables")
dir.create(data_dir,  showWarnings = FALSE, recursive = TRUE)
dir.create(table_dir, showWarnings = FALSE, recursive = TRUE)

read_xpt <- function(f) {
  path <- file.path(data_raw_dir, paste0(f, ".XPT"))
  if (!file.exists(path)) stop("Missing ", path, ". Run R/00_download_data.R first.")
  foreign::read.xport(path)
}

demo  <- read_xpt("DEMO_J")
bmx   <- read_xpt("BMX_J")
bpx   <- read_xpt("BPX_J")
bpq   <- read_xpt("BPQ_J")
slq   <- read_xpt("SLQ_J")
diq   <- read_xpt("DIQ_J")
smq   <- read_xpt("SMQ_J")
tchol <- read_xpt("TCHOL_J")
hdl   <- read_xpt("HDL_J")

# ---------------------------------------------------------------------------
# 1. Blood pressure: mean of up to three seated readings (AHA/ACC 2017)
#    SBP >= 130 or DBP >= 80 mmHg defines hypertension at the examination.
# ---------------------------------------------------------------------------
bp <- bpx %>%
  transmute(
    SEQN,
    sbp = rowMeans(cbind(BPXSY1, BPXSY2, BPXSY3), na.rm = TRUE),
    dbp = rowMeans(cbind(BPXDI1, BPXDI2, BPXDI3), na.rm = TRUE),
    n_bp_readings = rowSums(!is.na(cbind(BPXSY1, BPXSY2, BPXSY3)))
  ) %>%
  mutate(
    sbp = ifelse(is.nan(sbp), NA_real_, sbp),
    dbp = ifelse(is.nan(dbp), NA_real_, dbp)
  )

# ---------------------------------------------------------------------------
# 2. Merge all files onto the demographics file
# ---------------------------------------------------------------------------
dat <- demo %>%
  select(
    SEQN, SDMVPSU, SDMVSTRA, WTMEC2YR,
    age = RIDAGEYR, gender = RIAGENDR, race_raw = RIDRETH3, educ_raw = DMDEDUC2
  ) %>%
  left_join(bp,    by = "SEQN") %>%
  left_join(bpq %>% select(SEQN, BPQ020, BPQ050A), by = "SEQN") %>%
  left_join(slq %>% select(SEQN, SLD012), by = "SEQN") %>%
  left_join(bmx %>% select(SEQN, BMXBMI), by = "SEQN") %>%
  left_join(diq %>% select(SEQN, DIQ010), by = "SEQN") %>%
  left_join(smq %>% select(SEQN, SMQ020, SMQ040), by = "SEQN") %>%
  left_join(tchol %>% select(SEQN, LBXTC), by = "SEQN") %>%
  left_join(hdl %>% select(SEQN, LBDHDD), by = "SEQN")

# ---------------------------------------------------------------------------
# 3. Derive analysis variables
# ---------------------------------------------------------------------------
dat <- dat %>%
  mutate(
    # --- Exposure: self-reported usual sleep duration (hours per night) ------
    sleep_hours = SLD012,
    sleep_cat = factor(
      case_when(
        is.na(sleep_hours)       ~ NA_character_,
        sleep_hours < 7          ~ "Short (<7 h)",
        sleep_hours < 9          ~ "Reference (7-<9 h)",
        TRUE                     ~ "Long (9+ h)"
      ),
      levels = c("Reference (7-<9 h)", "Short (<7 h)", "Long (9+ h)")
    ),

    # --- Outcome: hypertension ------------------------------------------------
    # Examination: mean SBP >= 130 or mean DBP >= 80 mmHg
    # Questionnaire: ever told by a clinician (BPQ020 == 1) or currently taking
    # prescribed blood-pressure medication (BPQ050A == 1)
    told_htn  = ifelse(BPQ020 == 1, TRUE, ifelse(BPQ020 == 2, FALSE, NA)),
    # BPQ050A is only asked of people who were told to take medication; a
    # missing value therefore means "not taking prescribed BP medication".
    on_bp_med = BPQ050A %in% 1,
    bp_elevated = ifelse(!is.na(sbp) & !is.na(dbp), sbp >= 130 | dbp >= 80, NA),
    hypertension = case_when(
      !is.na(bp_elevated) ~ as.integer(bp_elevated | told_htn %in% TRUE | on_bp_med),
      told_htn %in% TRUE | on_bp_med ~ 1L,
      TRUE ~ NA_integer_
    ),

    # --- Covariates -----------------------------------------------------------
    sex = factor(gender, levels = c(1, 2), labels = c("Male", "Female")),
    age_cat = factor(cut(age, breaks = c(19, 44, 64, 85), labels = c("20-44", "45-64", "65+"))),
    race_eth = factor(
      case_when(
        race_raw == 1              ~ "Hispanic",
        race_raw == 2              ~ "Hispanic",
        race_raw == 3              ~ "Non-Hispanic White",
        race_raw == 4              ~ "Non-Hispanic Black",
        race_raw == 6              ~ "Non-Hispanic Asian",
        race_raw == 7              ~ "Other/Multiracial",
        TRUE                       ~ NA_character_
      ),
      levels = c("Non-Hispanic White", "Non-Hispanic Black", "Hispanic",
                 "Non-Hispanic Asian", "Other/Multiracial")
    ),
    education = factor(
      case_when(
        educ_raw %in% c(1, 2) ~ "Less than high school",
        educ_raw == 3         ~ "High school/GED",
        educ_raw == 4         ~ "Some college",
        educ_raw == 5         ~ "College graduate or above",
        TRUE                  ~ NA_character_
      ),
      levels = c("College graduate or above", "Some college",
                 "High school/GED", "Less than high school")
    ),
    bmi = BMXBMI,
    bmi_cat = factor(
      case_when(
        is.na(bmi)     ~ NA_character_,
        bmi < 25       ~ "BMI <25",
        bmi < 30       ~ "BMI 25-<30",
        TRUE           ~ "BMI >=30"
      ),
      levels = c("BMI <25", "BMI 25-<30", "BMI >=30")
    ),
    diabetes = factor(
      case_when(
        DIQ010 == 1            ~ "Yes",
        DIQ010 %in% c(2, 3)    ~ "No",   # "No" or "borderline" -> not diagnosed
        TRUE                   ~ NA_character_
      ),
      levels = c("No", "Yes")
    ),
    smoking = factor(
      case_when(
        SMQ020 == 1 & SMQ040 == 1 ~ "Current",
        SMQ020 == 1 & SMQ040 %in% c(2, 3) ~ "Former",
        SMQ020 == 2               ~ "Never",
        TRUE                      ~ NA_character_
      ),
      levels = c("Never", "Former", "Current")
    ),
    total_chol = LBXTC,
    hdl = LBDHDD
  )

# ---------------------------------------------------------------------------
# 4. Sample-selection flow
# ---------------------------------------------------------------------------
flow <- tibble(
  step = c(
    "NHANES 2017-2018 participants (all ages)",
    "Adults aged >= 20 years",
    "Adults with valid sleep duration (SLD012)",
    "Adults with hypertension status ascertainable",
    "Adults with complete covariate data (analytic sample)"
  ),
  n = c(
    nrow(dat),
    sum(dat$age >= 20),
    sum(dat$age >= 20 & !is.na(dat$sleep_cat)),
    sum(dat$age >= 20 & !is.na(dat$sleep_cat) & !is.na(dat$hypertension)),
    sum(dat$age >= 20 & !is.na(dat$sleep_cat) & !is.na(dat$hypertension) &
          !is.na(dat$age) & !is.na(dat$sex) & !is.na(dat$race_eth) &
          !is.na(dat$education) & !is.na(dat$bmi) & !is.na(dat$diabetes) &
          !is.na(dat$smoking))
  )
)
write.csv(flow, file.path(table_dir, "sample_flow.csv"), row.names = FALSE)
print(as.data.frame(flow))

# ---------------------------------------------------------------------------
# 5. Analytic dataset and save
# ---------------------------------------------------------------------------
analytic <- dat %>%
  filter(
    age >= 20,
    !is.na(sleep_cat), !is.na(hypertension),
    !is.na(sex), !is.na(race_eth), !is.na(education),
    !is.na(bmi), !is.na(diabetes), !is.na(smoking)
  ) %>%
  select(
    SEQN, sleep_cat, sleep_hours, hypertension, sbp, dbp,
    told_htn, on_bp_med,
    age, age_cat, sex, race_eth, education, bmi, bmi_cat,
    diabetes, smoking, total_chol, hdl,
    weight = WTMEC2YR, strata = SDMVSTRA, psu = SDMVPSU
  ) %>%
  mutate(across(where(is.character), as.factor))

write.csv(analytic, file.path(data_dir, "nhanes_2017_2018_analytic.csv"),
          row.names = FALSE, na = "")
saveRDS(analytic, file.path(data_dir, "nhanes_2017_2018_analytic.rds"))

message("Analytic sample: n = ", nrow(analytic),
        " | weighted hypertension prevalence = ",
        round(100 * weighted.mean(analytic$hypertension, analytic$weight), 1), "% (unadjusted)")