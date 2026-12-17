# Sleep Duration and Hypertension Among US Adults — NHANES 2017–2018

**A survey-weighted cross-sectional analysis in R: complex survey design, weighted prevalence, logistic regression and subgroup analysis.**

[English](#english) | [中文](#中文)

![R](https://img.shields.io/badge/R-4.x-276DC3?logo=r&logoColor=white)
![Data](https://img.shields.io/badge/data-NHANES%202017--2018-1b3a5c)
![Design](https://img.shields.io/badge/design-survey--weighted%20cross--sectional-2a9d8f)
![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)
[![Reproduce analysis](https://github.com/renguangxi202-glitch/nhanes-sleep-hypertension/actions/workflows/reproduce.yml/badge.svg)](https://github.com/renguangxi202-glitch/nhanes-sleep-hypertension/actions/workflows/reproduce.yml)

---

## English

### Overview

Does sleep duration relate to hypertension among US adults? This repository answers that question with a fully reproducible secondary analysis of the **National Health and Nutrition Examination Survey (NHANES) 2017–2018** public-use files, using the `survey` package in R to account for the complex sampling design.

The project covers the full analytical workflow of a descriptive epidemiological study:

1. **Data acquisition & preparation** — downloading NHANES XPT files from CDC, merging 9 files by respondent ID (`SEQN`), deriving the exposure, outcome and covariates, and documenting the sample-selection flow;
2. **Survey-weighted description** — Table 1 by sleep-duration category and weighted hypertension prevalence with 95% CIs;
3. **Multivariable modelling** — three stepwise survey-weighted logistic models (`svyglm`) reporting odds ratios;
4. **Exploratory subgroup analysis** — sex and age-group strata with interaction tests;
5. **Figures** — weighted prevalence plot, forest plot of odds ratios and a subgroup forest plot.

### Research question

Among US adults aged ≥ 20 years participating in NHANES 2017–2018, is self-reported sleep duration (< 7 h, 7–< 9 h, ≥ 9 h per night) associated with the prevalence of hypertension, after accounting for demographic, socioeconomic and lifestyle factors?

### Data and methods

**Data source:** CDC / National Center for Health Statistics, NHANES 2017–2018 (cycle "J", public-use files). Nine files are used: `DEMO_J`, `BMX_J`, `BPX_J`, `BPQ_J`, `SLQ_J`, `DIQ_J`, `SMQ_J`, `TCHOL_J` and `HDL_J`.

**Sample-selection flow** (see `outputs/tables/sample_flow.csv`):

| Step | n |
|---|---:|
| NHANES 2017–2018 participants (all ages) | 9,254 |
| Adults aged ≥ 20 years | 5,569 |
| Adults with valid sleep duration (`SLD012`) | 5,522 |
| Adults with hypertension status ascertainable | 5,150 |
| Adults with complete covariate data (analytic sample) | **4,963** |

**Exposure — sleep duration:** usual hours of sleep per night from the sleep questionnaire (`SLD012`), categorised as **short (< 7 h)**, **reference (7–< 9 h)** and **long (≥ 9 h)**, following the sleep-duration recommendations of the American Academy of Sleep Medicine and Sleep Research Society.

**Outcome — hypertension:** defined as any of (a) mean of up to three seated examinations with systolic blood pressure ≥ 130 mmHg, (b) diastolic blood pressure ≥ 80 mmHg, (c) self-reported clinician diagnosis of high blood pressure (`BPQ020 = 1`), or (d) currently taking prescribed blood-pressure medication (`BPQ050A = 1`).

**Covariates:** age (per 10 years in models), sex, race/ethnicity (non-Hispanic White as reference, non-Hispanic Black, Hispanic, non-Hispanic Asian, other/multiracial), education (college graduate or above as reference), BMI (per 5 kg/m² in models), diabetes (`DIQ010`, "yes" vs. "no/borderline" or "no"), and smoking status (never, former, current).

**Statistical analysis:**

- Survey design: `svydesign(ids = ~SDMVPSU, strata = ~SDMVSTRA, weights = ~WTMEC2YR, nest = TRUE)` — PSUs, strata and the 2-year MEC examination weight.
- Weighted means and proportions via `svymean` / `svyby`; group comparisons via `svychisq` (adjusted Wald F test) for categorical variables and `regTermTest` on a survey GLM for continuous variables.
- Logistic regression via `svyglm(family = quasibinomial())`:
  - **Model 1** — unadjusted;
  - **Model 2** — + age, sex, race/ethnicity;
  - **Model 3** — + education, BMI, diabetes, smoking status.
- **95% CI for odds ratios** use the normal approximation (Wald): a single NHANES 2-year cycle has 15 design degrees of freedom, and Model 3 estimates 15 slope parameters, so the residual design df is 0 and t-based intervals are undefined. This is noted transparently because it is a known pitfall of NHANES analyses with single-cycle data.
- **Subgroup analyses:** Model 3 re-fitted within strata of sex and age group; interaction p-values from Wald chi-square tests on the `sleep × subgroup` interaction terms (2 df for sex, 4 df for age group). These are exploratory.

### Results

#### Weighted hypertension prevalence

Hypertension prevalence was **52.9% (95% CI 49.9–55.9)** overall (n = 4,963), and was similar across sleep-duration categories: **54.2%** for short sleep, **51.5%** for the reference category, and **55.0%** for long sleep (P = 0.274). Prevalence was higher in men (58.0%, 54.4–61.7) than in women (48.0%, 44.5–51.5).

![Weighted prevalence by sleep duration](outputs/figures/fig1_prevalence_by_sleep.png)

#### Table 1 (selected characteristics, survey-weighted)

| Characteristic | Overall (n = 4,963) | Short (< 7 h; n = 1,275) | Reference (7–< 9 h; n = 2,546) | Long (≥ 9 h; n = 1,142) | P value |
|---|---:|---:|---:|---:|---:|
| Age, years — mean (SE) | 48.3 (0.6) | 47.7 (0.6) | 47.9 (0.7) | 50.3 (1.0) | 0.052 |
| Male, % | 48.3 | 57.0 | 47.8 | 39.3 | <0.001 |
| Non-Hispanic White, % | 62.9 | 58.9 | 65.7 | 59.9 | 0.126 |
| College graduate or above, % | 31.0 | 24.0 | 36.8 | 23.5 | 0.002 |
| BMI, kg/m² — mean (SE) | 29.9 (0.3) | 30.6 (0.4) | 29.7 (0.3) | 29.4 (0.3) | 0.005 |
| Obesity (BMI ≥ 30), % | 42.9 | 45.7 | 42.4 | 40.9 | 0.224 |
| Diabetes, % | 11.5 | 10.8 | 11.2 | 13.2 | 0.323 |
| Current smoking, % | 13.8 | 16.9 | 12.1 | 14.9 | 0.013 |
| Systolic BP, mmHg — mean (SE) | 123.7 (0.5) | 124.2 (0.7) | 123.0 (0.6) | 124.7 (0.7) | 0.128 |
| Diastolic BP, mmHg — mean (SE) | 72.4 (0.6) | 73.9 (0.8) | 72.4 (0.6) | 70.8 (0.8) | 0.009 |
| Hypertension, % (95% CI) | 52.9 (49.9–55.9) | 54.2 (50.2–58.2) | 51.5 (48.1–54.9) | 55.0 (49.7–60.2) | 0.274 |

The complete weighted Table 1 (all race/ethnicity, education, BMI category and smoking levels) is in `outputs/tables/table1_weighted_characteristics.csv`.

#### Sleep duration and hypertension: survey-weighted logistic regression

| Sleep duration (ref: 7–< 9 h) | Model 1 OR (95% CI) | p | Model 2 OR (95% CI) | p | Model 3 OR (95% CI) | p |
|---|---|---:|---|---:|---|---:|
| Short (< 7 h) | 1.11 (0.96–1.29) | 0.147 | 1.04 (0.89–1.20) | 0.635 | 0.93 (0.78–1.12) | 0.466 |
| Long (≥ 9 h) | 1.15 (0.92–1.44) | 0.222 | 1.06 (0.86–1.32) | 0.568 | 1.03 (0.84–1.26) | 0.776 |

*Model 1: unadjusted. Model 2: adjusted for age (per 10 y), sex, race/ethnicity. Model 3: additionally adjusted for education, BMI (per 5 kg/m²), diabetes and smoking status.*

In the unadjusted model both short and long sleep were directionally associated with higher odds of hypertension, but the confidence intervals included the null. After adjustment for demographic and socioeconomic factors (Model 2) the estimates were close to 1, and in the fully adjusted model (Model 3) **sleep duration was not associated with hypertension** (short sleep OR 0.93, 95% CI 0.78–1.12; long sleep OR 1.03, 95% CI 0.84–1.26).

![Forest plot of odds ratios](outputs/figures/fig2_forest_or.png)

#### Exploratory subgroup analyses (Model 3)

| Subgroup | n | Short (< 7 h) OR (95% CI) | Long (≥ 9 h) OR (95% CI) |
|---|---:|---|---|
| Female | 2,563 | 1.00 (0.67–1.51) | 1.35 (1.06–1.71) |
| Male | 2,400 | 0.87 (0.60–1.26) | 0.73 (0.47–1.12) |
| Age 20–44 | 1,852 | 0.88 (0.59–1.33) | 0.83 (0.57–1.20) |
| Age 45–64 | 1,814 | 0.92 (0.61–1.39) | 1.03 (0.76–1.39) |
| Age 65+ | 1,297 | 1.05 (0.58–1.89) | 1.70 (1.03–2.80) |

There was statistical evidence of effect modification by sex (p-interaction = 0.018) and age group (p-interaction = 0.004). Among women, long sleep was associated with higher odds of hypertension (OR 1.35, 95% CI 1.06–1.71), and among adults aged 65+ the estimate for long sleep was 1.70 (1.03–2.80). These subgroup findings are **exploratory**, were not adjusted for multiple comparisons, and should be interpreted with caution.

![Subgroup forest plot](outputs/figures/fig3_subgroup_forest.png)

### Reproducing the analysis

```bash
git clone https://github.com/renguangxi202-glitch/nhanes-sleep-hypertension.git
cd nhanes-sleep-hypertension
Rscript R/run_all.R        # downloads data (if missing) -> tables + figures, ~1 minute
```

Requirements: R ≥ 4.1 and the packages `survey`, `dplyr`, `ggplot2`, `patchwork`, `foreign` (base R).
The cleaned analytic dataset (`data/nhanes_2017_2018_analytic.csv` and `.rds`) is included in the repository, so the analysis scripts (`R/02_describe.R` to `R/04_figures.R`) can be run without re-downloading the raw files. `R/run_all.R` reproduces everything from scratch.

### Repository structure

```
nhanes-sleep-hypertension/
├── R/
│   ├── 00_download_data.R   # download the 9 NHANES 2017-2018 XPT files from CDC
│   ├── 01_prepare_data.R    # merge, derive variables, sample flow, analytic dataset
│   ├── 02_describe.R        # Table 1 + weighted prevalence estimates
│   ├── 03_models.R          # svyglm models, ORs, subgroup analyses, interaction tests
│   ├── 04_figures.R         # fig1-fig3 (PNG, 220 dpi)
│   └── run_all.R            # one-command pipeline
├── data/
│   ├── nhanes_2017_2018_analytic.csv
│   └── nhanes_2017_2018_analytic.rds
├── data-raw/                # NHANES XPT files (downloaded on demand; git-ignored)
├── outputs/
│   ├── figures/             # fig1_prevalence_by_sleep.png, fig2_forest_or.png, fig3_subgroup_forest.png
│   └── tables/              # sample_flow, table1, prevalence_estimates, or_table, subgroup_or, ...
├── tests/
│   └── check_outputs.R      # sanity checks on the generated outputs
└── README.md
```

### Limitations

- **Cross-sectional design:** exposure and outcome were measured at the same time; no temporal or causal inference is possible (reverse causation is plausible, e.g. sleep problems caused by illness or medication).
- **Self-reported, single-item sleep duration:** does not distinguish weekday/weekend sleep, does not capture sleep quality, insomnia, sleep apnoea or shift work; measurement error is likely non-differential but could also bias estimates towards the null.
- **Outcome definition includes lifetime self-report:** "ever told by a clinician" includes historical diagnoses, so the weighted prevalence (52.9%) is higher than estimates based on measured BP or current medication alone; the definition also relies on self-report and could be affected by access to care.
- **Complete-case analysis:** participants with missing covariates were excluded (5,150 → 4,963); multiple imputation was not performed.
- **Survey design df:** single 2-year cycle, design df = 15; 95% CIs use the normal approximation (see Methods). Estimates are not directly comparable across cycles without re-weighting.
- **Residual confounding:** factors such as anxiety/depression, alcohol intake, physical activity, sodium intake, sleep disorders and occupational stress were not adjusted for.
- **Exploratory subgroups:** multiple comparisons not accounted for; interaction tests have low power.

### Data source and references

- CDC, National Center for Health Statistics. NHANES 2017–2018 public-use data files. https://wwwn.cdc.gov/nchs/nhanes/continuousnhanes/default.aspx?BeginYear=2017
- Whelton PK, et al. 2017 ACC/AHA guideline for the prevention, detection, evaluation, and management of high blood pressure in adults. *Hypertension*. 2018;71(6):e13–e115. doi:10.1161/HYP.0000000000000065
- Watson NF, et al. Recommended amount of sleep for a healthy adult: a joint consensus statement of the American Academy of Sleep Medicine and Sleep Research Society. *Sleep*. 2015;38(6):843–844. doi:10.5665/sleep.4716
- Lumley T. Analysis of complex survey samples. *Journal of Statistical Software*. 2004;9(8):1–19.
- NHANES tutorials: https://wwwn.cdc.gov/nchs/nhanes/tutorials/module1.aspx

### Related open-source projects

- [SilentSpringInstitute/RNHANES](https://github.com/SilentSpringInstitute/RNHANES) — R package for importing and analyzing NHANES data
- [cjendres1/nhanes](https://github.com/cjendres1/nhanes) — R package of NHANES data and helper functions
- [john-m-burleson/NHANES-R-Programming](https://github.com/john-m-burleson/NHANES-R-Programming) — NHANES data analysis with R
- [kaz-yos/tableone](https://github.com/kaz-yos/tableone) — "Table 1" in R (survey-aware)
- [ddsjoberg/gtsummary](https://github.com/ddsjoberg/gtsummary) — presentation-ready summary tables (incl. survey designs)
- [ropensci/fingertipsR](https://github.com/ropensci/fingertipsR) — public health data API (Public Health England)

---

## 中文

### 项目简介

美国成年人的睡眠时长与高血压之间有关系吗？本仓库使用 R 语言的 `survey` 包，对 **美国国家健康与营养调查（NHANES）2017–2018** 公开数据文件进行了一项完全可复现的二次横断面分析，以正确处理复杂的抽样设计。

项目覆盖了描述性流行病学研究的完整流程：

1. **数据获取与清理** — 从 CDC 下载 NHANES 的 XPT 文件，按受访者编号（`SEQN`）合并 9 个数据文件，派生暴露、结局与协变量，并记录样本筛选流程；
2. **复杂抽样加权描述** — 按睡眠时长分组的基线特征表（Table 1）与加权高血压患病率及 95% CI；
3. **多因素建模** — 3 个逐步调整的复杂抽样加权 logistic 模型（`svyglm`），报告 OR；
4. **探索性亚组分析** — 按性别、年龄组分层，并做交互作用检验；
5. **图表** — 加权患病率图、OR 森林图、亚组森林图。

### 研究问题

在 NHANES 2017–2018 的 20 岁及以上美国成年人中，在考虑人口学、社会经济与生活方式因素后，自报睡眠时长（每晚 <7 h、7–<9 h、≥9 h）是否与高血压患病率相关？

### 数据与方法

**数据来源：** 美国 CDC 国家卫生统计中心 NHANES 2017–2018（"J" 周期）公开数据文件，共使用 9 个文件：`DEMO_J`、`BMX_J`、`BPX_J`、`BPQ_J`、`SLQ_J`、`DIQ_J`、`SMQ_J`、`TCHOL_J`、`HDL_J`。

**样本筛选流程**（见 `outputs/tables/sample_flow.csv`）：

| 步骤 | n |
|---|---:|
| NHANES 2017–2018 全部参与者 | 9,254 |
| 年龄 ≥ 20 岁的成年人 | 5,569 |
| 睡眠时长（`SLD012`）有效的成年人 | 5,522 |
| 可判定高血压状态的成年人 | 5,150 |
| 协变量完整的成年人（分析样本） | **4,963** |

**暴露 — 睡眠时长：** 来自睡眠问卷的每晚平均睡眠小时数（`SLD012`），分为**短睡眠（<7 h）**、**参照组（7–<9 h）**和**长睡眠（≥9 h）**，切点参照美国睡眠医学学会（AASM）与睡眠研究学会（SRS）的成人睡眠时长推荐。

**结局 — 高血压：** 满足以下任意一项即定义为高血压：(a) 最多 3 次坐位血压测量的平均值，收缩压 ≥ 130 mmHg；(b) 舒张压 ≥ 80 mmHg；(c) 自报曾被临床医生诊断为高血压（`BPQ020 = 1`）；(d) 目前正在服用处方降压药（`BPQ050A = 1`）。

**协变量：** 年龄（模型中每 10 岁）、性别、种族/族裔（以非西班牙裔白人为参照，另有非西班牙裔黑人、西班牙裔、非西班牙裔亚裔、其他/多族裔）、教育程度（以大学本科及以上为参照）、BMI（模型中每 5 kg/m²）、糖尿病（`DIQ010`，"是" vs. "否/临界"）以及吸烟状态（从不、既往、现在）。

**统计分析：**

- 复杂抽样设计：`svydesign(ids = ~SDMVPSU, strata = ~SDMVSTRA, weights = ~WTMEC2YR, nest = TRUE)`，即 PSU、分层与 2 年 MEC 检查权重。
- 加权均值与比例使用 `svymean` / `svyby`；组间比较：分类变量用 `svychisq`（校正 Wald F 检验），连续变量用 `regTermTest`（基于复杂抽样 GLM）。
- 复杂抽样加权 logistic 回归：`svyglm(family = quasibinomial())`：
  - **模型 1** — 未调整；
  - **模型 2** — + 年龄、性别、种族/族裔；
  - **模型 3** — + 教育程度、BMI、糖尿病、吸烟状态。
- **OR 的 95% CI** 采用正态近似（Wald）：NHANES 单个 2 年周期的设计自由度为 15，而模型 3 估计了 15 个斜率参数，残差设计自由度 = 0，t 分布置信区间无法定义。此处如实说明，因为这是单周期 NHANES 分析中一个常见的技术陷阱。
- **亚组分析：** 在性别、年龄组各层内重新拟合模型 3；交互作用 p 值来自对 `睡眠 × 亚组` 交互项（性别 2 个自由度，年龄组 4 个自由度）的 Wald 卡方检验。亚组分析为探索性。

### 结果

#### 加权高血压患病率

总体加权高血压患病率为 **52.9%（95% CI 49.9–55.9）**（n = 4,963）。不同睡眠时长组之间患病率相近：短睡眠 **54.2%**、参照组 **51.5%**、长睡眠 **55.0%**（P = 0.274）。男性患病率（58.0%，54.4–61.7）高于女性（48.0%，44.5–51.5）。

![按睡眠时长的加权高血压患病率](outputs/figures/fig1_prevalence_by_sleep.png)

#### Table 1（部分特征，复杂抽样加权）

| 特征 | 总体（n = 4,963） | 短睡眠（<7 h；n = 1,275） | 参照（7–<9 h；n = 2,546） | 长睡眠（≥9 h；n = 1,142） | P 值 |
|---|---:|---:|---:|---:|---:|
| 年龄（岁），均值 (SE) | 48.3 (0.6) | 47.7 (0.6) | 47.9 (0.7) | 50.3 (1.0) | 0.052 |
| 男性，% | 48.3 | 57.0 | 47.8 | 39.3 | <0.001 |
| 非西班牙裔白人，% | 62.9 | 58.9 | 65.7 | 59.9 | 0.126 |
| 大学本科及以上，% | 31.0 | 24.0 | 36.8 | 23.5 | 0.002 |
| BMI（kg/m²），均值 (SE) | 29.9 (0.3) | 30.6 (0.4) | 29.7 (0.3) | 29.4 (0.3) | 0.005 |
| 肥胖（BMI ≥ 30），% | 42.9 | 45.7 | 42.4 | 40.9 | 0.224 |
| 糖尿病，% | 11.5 | 10.8 | 11.2 | 13.2 | 0.323 |
| 现在吸烟，% | 13.8 | 16.9 | 12.1 | 14.9 | 0.013 |
| 收缩压（mmHg），均值 (SE) | 123.7 (0.5) | 124.2 (0.7) | 123.0 (0.6) | 124.7 (0.7) | 0.128 |
| 舒张压（mmHg），均值 (SE) | 72.4 (0.6) | 73.9 (0.8) | 72.4 (0.6) | 70.8 (0.8) | 0.009 |
| 高血压，%（95% CI） | 52.9 (49.9–55.9) | 54.2 (50.2–58.2) | 51.5 (48.1–54.9) | 55.0 (49.7–60.2) | 0.274 |

完整的加权 Table 1（含全部种族/族裔、教育、BMI 分类、吸烟水平）见 `outputs/tables/table1_weighted_characteristics.csv`。

#### 睡眠时长与高血压：复杂抽样加权 logistic 回归

| 睡眠时长（参照：7–<9 h） | 模型 1 OR (95% CI) | p | 模型 2 OR (95% CI) | p | 模型 3 OR (95% CI) | p |
|---|---|---:|---|---:|---|---:|
| 短睡眠（<7 h） | 1.11 (0.96–1.29) | 0.147 | 1.04 (0.89–1.20) | 0.635 | 0.93 (0.78–1.12) | 0.466 |
| 长睡眠（≥9 h） | 1.15 (0.92–1.44) | 0.222 | 1.06 (0.86–1.32) | 0.568 | 1.03 (0.84–1.26) | 0.776 |

*模型 1：未调整；模型 2：调整年龄（每 10 岁）、性别、种族/族裔；模型 3：再调整教育程度、BMI（每 5 kg/m²）、糖尿病、吸烟状态。*

在未调整模型中，短睡眠与长睡眠的 OR 方向都提示高血压风险升高，但置信区间均包含 1。调整人口学与社会经济因素（模型 2）后，估计值接近 1；在完全调整模型（模型 3）中，**睡眠时长与高血压无统计学关联**（短睡眠 OR 0.93，95% CI 0.78–1.12；长睡眠 OR 1.03，95% CI 0.84–1.26）。

![OR 森林图](outputs/figures/fig2_forest_or.png)

#### 探索性亚组分析（模型 3）

| 亚组 | n | 短睡眠（<7 h）OR (95% CI) | 长睡眠（≥9 h）OR (95% CI) |
|---|---:|---|---|
| 女性 | 2,563 | 1.00 (0.67–1.51) | 1.35 (1.06–1.71) |
| 男性 | 2,400 | 0.87 (0.60–1.26) | 0.73 (0.47–1.12) |
| 20–44 岁 | 1,852 | 0.88 (0.59–1.33) | 0.83 (0.57–1.20) |
| 45–64 岁 | 1,814 | 0.92 (0.61–1.39) | 1.03 (0.76–1.39) |
| ≥65 岁 | 1,297 | 1.05 (0.58–1.89) | 1.70 (1.03–2.80) |

交互作用检验提示性别（p = 0.018）和年龄组（p = 0.004）存在效应修饰。在女性中，长睡眠与更高的高血压患病风险相关（OR 1.35，95% CI 1.06–1.71）；在 ≥65 岁老年人中，长睡眠的 OR 为 1.70（1.03–2.80）。这些亚组结果属于**探索性分析**，未进行多重比较校正，应谨慎解读。

![亚组森林图](outputs/figures/fig3_subgroup_forest.png)

### 复现方法

```bash
git clone https://github.com/renguangxi202-glitch/nhanes-sleep-hypertension.git
cd nhanes-sleep-hypertension
Rscript R/run_all.R        # 如缺少原始数据则自动下载，生成全部表格与图，约 1 分钟
```

环境要求：R ≥ 4.1，以及 `survey`、`dplyr`、`ggplot2`、`patchwork`、`foreign`（R 自带）包。
仓库已包含清理后的分析数据集（`data/nhanes_2017_2018_analytic.csv` 与 `.rds`），因此无需重新下载原始文件即可运行分析脚本（`R/02_describe.R` 至 `R/04_figures.R`）；`R/run_all.R` 则可以从头完整复现。

### 目录结构

```
nhanes-sleep-hypertension/
├── R/
│   ├── 00_download_data.R   # 从 CDC 下载 9 个 NHANES 2017-2018 XPT 文件
│   ├── 01_prepare_data.R    # 合并、派生变量、样本流程、分析数据集
│   ├── 02_describe.R        # Table 1 + 加权患病率
│   ├── 03_models.R          # svyglm 模型、OR、亚组分析与交互检验
│   ├── 04_figures.R         # fig1-fig3（PNG，220 dpi）
│   └── run_all.R            # 一条命令跑通全流程
├── data/
│   ├── nhanes_2017_2018_analytic.csv
│   └── nhanes_2017_2018_analytic.rds
├── data-raw/                # NHANES XPT 原始文件（按需下载；已 git 忽略）
├── outputs/
│   ├── figures/             # fig1_prevalence_by_sleep.png, fig2_forest_or.png, fig3_subgroup_forest.png
│   └── tables/              # sample_flow, table1, prevalence_estimates, or_table, subgroup_or 等
├── tests/
│   └── check_outputs.R      # 对生成结果的合理性检查
└── README.md
```

### 局限性

- **横断面设计：** 暴露与结局同时测量，无法做时间先后或因果推断（反向因果可能成立，如疾病或药物导致睡眠问题）。
- **自报、单条目睡眠时长：** 不能区分工作日/周末睡眠，也未涵盖睡眠质量、失眠、睡眠呼吸暂停或倒班；测量误差很可能为非差异性，可能使估计偏向零值。
- **结局定义包含"曾被医生告知"：** 涵盖既往诊断史，因此加权患病率（52.9%）高于仅依赖实测血压或当前服药的定义；同时依赖自报，可能受医疗服务可及性影响。
- **完整病例分析：** 协变量缺失者被排除（5,150 → 4,963），未做多重插补。
- **抽样设计自由度：** 单个 2 年周期，设计自由度 = 15；95% CI 采用正态近似（见方法部分）。不同周期之间不重新加权不可直接比较。
- **残余混杂：** 未调整焦虑/抑郁、饮酒、体力活动、钠摄入、睡眠障碍、职业压力等因素。
- **探索性亚组：** 未考虑多重比较；交互检验效能有限。

### 数据来源与参考文献

- CDC, National Center for Health Statistics. NHANES 2017–2018 public-use data files. https://wwwn.cdc.gov/nchs/nhanes/continuousnhanes/default.aspx?BeginYear=2017
- Whelton PK, et al. 2017 ACC/AHA guideline for the prevention, detection, evaluation, and management of high blood pressure in adults. *Hypertension*. 2018;71(6):e13–e115. doi:10.1161/HYP.0000000000000065
- Watson NF, et al. Recommended amount of sleep for a healthy adult: a joint consensus statement of the American Academy of Sleep Medicine and Sleep Research Society. *Sleep*. 2015;38(6):843–844. doi:10.5665/sleep.4716
- Lumley T. Analysis of complex survey samples. *Journal of Statistical Software*. 2004;9(8):1–19.
- NHANES 教程：https://wwwn.cdc.gov/nchs/nhanes/tutorials/module1.aspx

### 相关开源项目

- [SilentSpringInstitute/RNHANES](https://github.com/SilentSpringInstitute/RNHANES) — 导入与分析 NHANES 数据的 R 包
- [cjendres1/nhanes](https://github.com/cjendres1/nhanes) — NHANES 数据与辅助函数 R 包
- [john-m-burleson/NHANES-R-Programming](https://github.com/john-m-burleson/NHANES-R-Programming) — 用 R 分析 NHANES 数据
- [kaz-yos/tableone](https://github.com/kaz-yos/tableone) — R 中的 Table 1（支持抽样设计）
- [ddsjoberg/gtsummary](https://github.com/ddsjoberg/gtsummary) — 可直接发表的汇总表（含 survey 设计支持）
- [ropensci/fingertipsR](https://github.com/ropensci/fingertipsR) — 公共卫生数据 API（英国 Public Health England）

---

*This is an educational secondary analysis of public data, not medical advice. 本项目为公开数据的教学性二次分析，不构成医学建议。*