# ============================================================================
# 00_download_data.R
# Downloads the NHANES 2017-2018 (cycle "J") public-use SAS transport files
# needed for the sleep-duration / hypertension analysis from the CDC server.
# Run from the repository root:   Rscript R/00_download_data.R
# ============================================================================

data_raw_dir <- "data-raw"
dir.create(data_raw_dir, showWarnings = FALSE, recursive = TRUE)

# CDC moved public NHANES files to this path; the legacy
# https://wwwn.cdc.gov/Nchs/Nhanes/2017-2018/ path now returns a 404 page.
base_url <- "https://wwwn.cdc.gov/Nchs/Data/Nhanes/Public/2017/DataFiles"

files <- c(
  "DEMO_J",   # demographics, survey weights and design variables
  "BMX_J",    # body measures (BMI)
  "BPX_J",    # blood pressure examination
  "BPQ_J",    # blood pressure questionnaire (diagnosis, medication)
  "SLQ_J",    # sleep disorders questionnaire (sleep duration)
  "DIQ_J",    # diabetes questionnaire
  "SMQ_J",    # smoking questionnaire
  "TCHOL_J",  # total cholesterol
  "HDL_J"     # HDL cholesterol
)

options(timeout = 300)

for (f in files) {
  dest <- file.path(data_raw_dir, paste0(f, ".XPT"))
  if (file.exists(dest) && file.info(dest)$size > 50e3) {
    message("Already present: ", dest)
    next
  }
  url <- paste0(base_url, "/", f, ".xpt")
  message("Downloading ", url)
  download.file(url, destfile = dest, mode = "wb", quiet = TRUE)
  # Guard against HTML error pages being saved under an .XPT name
  magic <- readChar(dest, nchars = 6, useBytes = TRUE)
  if (!identical(magic, "HEADER")) {
    stop("Download failed (not a SAS transport file): ", f)
  }
}

message("Done: ", length(files), " files in ", data_raw_dir)