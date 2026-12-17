# ============================================================================
# 04_figures.R
# Publication-ready figures for the NHANES sleep / hypertension analysis:
#   fig1: weighted hypertension prevalence by sleep duration (overall, by sex)
#   fig2: forest plot of odds ratios across Models 1-3
#   fig3: subgroup forest plot (sex, age group) from the fully adjusted model
# Run from the repository root:   Rscript R/04_figures.R
# ============================================================================

suppressPackageStartupMessages({
  library(ggplot2)
  library(patchwork)
})

table_dir <- file.path("outputs", "tables")
fig_dir   <- file.path("outputs", "figures")
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

# Shared visual identity across the portfolio
pal <- c(navy = "#1b3a5c", teal = "#2a9d8f", gold = "#e9c46a",
         coral = "#e76f51", slate = "#6c7a89")

sleep_order <- c("Short (<7 h)", "Reference (7-<9 h)", "Long (9+ h)")
sleep_cols  <- c("Short (<7 h)" = pal[["coral"]],
                 "Reference (7-<9 h)" = pal[["teal"]],
                 "Long (9+ h)" = pal[["navy"]])
term_cols   <- c("Short (<7 h)" = pal[["coral"]], "Long (9+ h)" = pal[["navy"]])

theme_portfolio <- function(base_size = 13) {
  theme_minimal(base_size = base_size) +
    theme(
      plot.title       = element_text(face = "bold", size = base_size + 2),
      plot.subtitle    = element_text(colour = "grey30"),
      plot.caption     = element_text(colour = "grey45", size = base_size - 3),
      panel.grid.minor = element_blank(),
      panel.grid.major = element_line(colour = "grey90", linewidth = 0.4),
      legend.position  = "bottom",
      strip.text       = element_text(face = "bold")
    )
}

# ---------------------------------------------------------------------------
# Figure 1: weighted prevalence by sleep duration
# ---------------------------------------------------------------------------
prev <- read.csv(file.path(table_dir, "prevalence_estimates.csv"), stringsAsFactors = FALSE)

pa_dat <- prev[prev$stratifier == "Overall" & prev$sleep_cat != "All", ]
pa_dat$sleep_cat <- factor(pa_dat$sleep_cat, levels = sleep_order)
ov <- prev[prev$stratifier == "Overall" & prev$sleep_cat == "All", ]

pA <- ggplot(pa_dat, aes(x = sleep_cat, y = prev_pct, fill = sleep_cat)) +
  geom_col(width = 0.62) +
  geom_errorbar(aes(ymin = ci_low, ymax = ci_high), width = 0.14, linewidth = 0.55) +
  geom_text(aes(y = ci_high + 1.4, label = sprintf("%.1f%%", prev_pct)),
            size = 3.7, vjust = 0) +
  scale_fill_manual(values = sleep_cols) +
  scale_y_continuous(limits = c(0, 72), breaks = seq(0, 70, 10),
                     expand = expansion(mult = c(0, 0.01))) +
  labs(title = "A. Overall",
       subtitle = sprintf("Weighted prevalence (95%% CI); overall %.1f%% (%.1f-%.1f), n = %s",
                          ov$prev_pct, ov$ci_low, ov$ci_high, format(ov$n, big.mark = ",")),
       x = NULL, y = "Hypertension prevalence (%)") +
  theme_portfolio() +
  theme(legend.position = "none", panel.grid.major.x = element_blank())

pb_dat <- prev[prev$stratifier == "Sex" & prev$sleep_cat != "All", ]
pb_dat$sleep_cat <- factor(pb_dat$sleep_cat, levels = sleep_order)
pb_dat$stratum   <- factor(pb_dat$stratum, levels = c("Male", "Female"))

pB <- ggplot(pb_dat, aes(x = sleep_cat, y = prev_pct, colour = stratum, group = stratum)) +
  geom_errorbar(aes(ymin = ci_low, ymax = ci_high), width = 0.16, linewidth = 0.6,
                position = position_dodge(width = 0.32)) +
  geom_point(size = 2.6, position = position_dodge(width = 0.32)) +
  scale_colour_manual(values = c(Male = pal[["navy"]], Female = pal[["slate"]])) +
  scale_y_continuous(limits = c(0, 72), breaks = seq(0, 70, 10),
                     expand = expansion(mult = c(0, 0.01))) +
  labs(title = "B. By sex", subtitle = "Weighted prevalence (95% CI)",
       x = NULL, y = NULL, colour = NULL) +
  theme_portfolio() +
  theme(panel.grid.major.x = element_blank())

fig1 <- pA + pB + plot_layout(widths = c(1.15, 1))
ggsave(file.path(fig_dir, "fig1_prevalence_by_sleep.png"), fig1,
       width = 11, height = 4.8, dpi = 220, bg = "white")

# ---------------------------------------------------------------------------
# Figure 2: forest plot of odds ratios (Models 1-3)
# ---------------------------------------------------------------------------
or_tab <- read.csv(file.path(table_dir, "or_table.csv"), stringsAsFactors = FALSE)
or_tab$model_id <- factor(or_tab$model_id, levels = c("Model 1", "Model 2", "Model 3"))
or_tab$term     <- factor(or_tab$term, levels = c("Short (<7 h)", "Long (9+ h)"))
or_tab <- or_tab[order(or_tab$model_id, or_tab$term), ]
y_lv <- rev(paste0(or_tab$model_id, ": ", or_tab$term))
or_tab$y_lab <- factor(paste0(or_tab$model_id, ": ", or_tab$term), levels = y_lv)
or_tab$lab   <- sprintf("%.2f (%.2f-%.2f)", or_tab$OR, or_tab$low, or_tab$high)

p_left <- ggplot(or_tab, aes(x = OR, y = y_lab, colour = term)) +
  geom_vline(xintercept = 1, linetype = "dashed", colour = "grey55") +
  geom_errorbar(aes(xmin = low, xmax = high), width = 0.22,
                orientation = "y", linewidth = 0.6) +
  geom_point(shape = 18, size = 3.9) +
  scale_colour_manual(values = term_cols, guide = "none") +
  scale_x_log10(breaks = c(0.8, 1, 1.25, 1.5),
                labels = c("0.80", "1.00", "1.25", "1.50"),
                limits = c(0.74, 1.55)) +
  labs(title = "Odds ratios for hypertension by sleep duration",
       subtitle = paste0("Survey-weighted logistic regression, reference: 7-<9 h sleep\n",
                         "Model 1: unadjusted; Model 2: + age, sex, race/ethnicity; ",
                         "Model 3: + education, BMI, diabetes, smoking"),
       x = "Odds ratio (log scale)", y = NULL) +
  theme_portfolio() +
  theme(panel.grid.major.y = element_blank(),
        plot.subtitle = element_text(colour = "grey30", size = 10.5, lineheight = 1.15))

p_right <- ggplot(or_tab, aes(x = 0, y = y_lab, label = lab)) +
  geom_text(size = 3.5, colour = "grey15") +
  labs(title = "OR (95% CI)", x = NULL, y = NULL) +
  theme_void(base_size = 12) +
  theme(plot.title = element_text(face = "bold", size = 11, hjust = 0.5))

fig2 <- p_left + p_right + plot_layout(widths = c(3.3, 1.15))
ggsave(file.path(fig_dir, "fig2_forest_or.png"), fig2,
       width = 10.5, height = 4.7, dpi = 220, bg = "white")

# ---------------------------------------------------------------------------
# Figure 3: subgroup forest plot (fully adjusted model)
# ---------------------------------------------------------------------------
sub_or <- read.csv(file.path(table_dir, "subgroup_or.csv"), stringsAsFactors = FALSE)
inter  <- read.csv(file.path(table_dir, "interaction_tests.csv"), stringsAsFactors = FALSE)

sub_or$term <- factor(sub_or$term, levels = c("Short (<7 h)", "Long (9+ h)"))
sub_or$y_lab <- factor(
  ifelse(sub_or$subgroup_var == "Sex", sub_or$subgroup, paste("Age", sub_or$subgroup)),
  levels = c("Age 65+", "Age 45-64", "Age 20-44", "Male", "Female")
)
sub_or$lab <- sprintf("%.2f (%.2f-%.2f)", sub_or$OR, sub_or$low, sub_or$high)

pint <- setNames(round(inter$p_interaction, 3), inter$subgroup_var)
facet_lab <- c("Short (<7 h)" = "A. Short sleep (<7 h)",
               "Long (9+ h)"  = "B. Long sleep (9+ h)")

fig3 <- ggplot(sub_or, aes(x = OR, y = y_lab, colour = term)) +
  geom_vline(xintercept = 1, linetype = "dashed", colour = "grey55") +
  geom_errorbar(aes(xmin = low, xmax = high), width = 0.22,
                orientation = "y", linewidth = 0.6) +
  geom_point(shape = 18, size = 3.4) +
  geom_text(aes(x = high * 1.15, label = lab), hjust = 0, size = 2.9,
            colour = "grey20", show.legend = FALSE) +
  scale_colour_manual(values = term_cols, guide = "none") +
  scale_x_log10(breaks = c(0.5, 0.75, 1, 1.5, 2),
                labels = c("0.5", "0.75", "1.0", "1.5", "2.0"),
                limits = c(0.45, 6.2)) +
  facet_wrap(~term, ncol = 1, labeller = as_labeller(facet_lab)) +
  labs(title = "Subgroup analyses from the fully adjusted model",
       subtitle = sprintf(paste0("Exploratory: odds ratio (95%% CI) for hypertension vs 7-<9 h sleep within each stratum; ",
                                 "p-interaction: sex %s, age %s"),
                          pint[["Sex"]], pint[["Age group"]]),
       caption = paste0("p-interaction from Wald chi-square tests (2 df for sex, 4 df for age group); ",
                        "not adjusted for multiple comparisons."),
       x = "Odds ratio (log scale)", y = NULL) +
  theme_portfolio() +
  theme(panel.grid.major.y = element_blank(),
        strip.text = element_text(face = "bold", hjust = 0, size = 10),
        plot.subtitle = element_text(colour = "grey30", size = 10.5))

ggsave(file.path(fig_dir, "fig3_subgroup_forest.png"), fig3,
       width = 10, height = 5.8, dpi = 220, bg = "white")

message("Figures written to ", fig_dir)