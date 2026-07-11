# Classifying Australian Electricity Demand with R

An applied statistical learning project that investigates whether regional and
time-based patterns can classify Australian electricity demand as **Low**,
**Medium** or **High**.

The analysis uses 13,440 half-hourly observations from five National
Electricity Market regions and compares five classification models in R.

## Live Analysis

[View the complete interactive HTML report](index.html)

After GitHub Pages is enabled, the report will also be available at:

`https://dannyhuang-2001.github.io/australian-electricity-demand-classification/`

## Key Result

The tuned Decision Tree produced the strongest reference performance:

- **74.4% accuracy**
- **0.743 macro precision**
- **0.744 macro recall**
- **0.741 macro F1-score**

Its interpretable decision rules also make it suitable for explaining how
region, hour of day and day of week relate to demand levels.

## Research Question

> Can region and time-based patterns help predict electricity demand levels?

The project converts continuous operational demand into three region-relative
classes. Region-wise tertiles are used because absolute demand varies greatly
between large regions such as New South Wales and smaller regions such as
Tasmania.

## Analysis Workflow

```mermaid
flowchart LR
    A["AEMO demand files"] --> B["Cleaning and integration"]
    B --> C["Feature engineering"]
    C --> D["Five classifiers"]
    D --> E["Tuning and evaluation"]
    E --> F["Demand insights"]
```

## Models Compared

| Model | Role in the analysis |
|---|---|
| Multinomial Logistic Regression | Interpretable linear baseline |
| Linear Discriminant Analysis | Distribution-based linear classifier |
| k-Nearest Neighbours | Local, distance-based nonlinear classifier |
| Radial SVM | Flexible nonlinear decision boundary |
| Decision Tree | Interpretable rule-based classifier |

All models were evaluated using accuracy and macro-averaged precision, recall
and F1-score so that each demand class contributed equally to the comparison.

## Feature Engineering

The final predictors were:

- `REGIONID` - electricity market region
- `HOUR` - hour extracted from the interval timestamp
- `DAY_OF_WEEK` - weekday extracted from the interval timestamp

`OPERATIONAL_DEMAND` was excluded from the predictors because it was used to
construct the target variable. Including it would create direct target leakage.

## Key Insights

- Demand varies substantially across Australian regions.
- Average demand follows a strong daily cycle and peaks in the evening.
- Weekend and lower-usage periods contain a larger proportion of Low demand.
- Nonlinear methods outperformed the simpler linear models.
- Medium demand was harder to distinguish because it lies between the Low and
  High class boundaries.
- Model interpretability is valuable when results must be communicated to
  planners, operators and policymakers.

## Technology Stack

- **Language:** R
- **Data manipulation:** dplyr, tidyr, tibble
- **Visualisation:** ggplot2, patchwork
- **Modelling:** caret, nnet, MASS, class, e1071, rpart
- **Reporting:** R Markdown, knitr

## Repository Structure

```text
.
├── index.html
├── analysis.R
├── DATA.md
├── install_packages.R
├── .gitignore
└── README.md
```

## Run the Analysis

Install the required R packages:

```r
source("install_packages.R")
```

Place `combined_demand.csv` in the repository root, then run:

```r
source("analysis.R")
```

The expected dataset schema and official source are documented in
[`DATA.md`](DATA.md).

## Methodological Limitations

- The reference analysis uses a stratified random 80/20 split. A production
  forecasting study should use a chronological or rolling-origin evaluation.
- Region-wise demand thresholds were calculated before model splitting in the
  reference analysis. A stricter pipeline would estimate thresholds from the
  training period only.
- The dataset covers approximately eight weeks, so it does not represent full
  seasonal variation.
- Weather, electricity prices, public holidays and rooftop solar generation
  were not included as predictors.
- The target represents relative demand within each region, not an operational
  forecast of demand in megawatts.

## Next Steps

- Replace the random split with rolling time-series cross-validation.
- Learn class thresholds exclusively from training windows.
- Add weather, price, holiday and solar-generation features.
- Extend the analysis across multiple seasons and years.
- Package preprocessing and evaluation into tested R functions.

## Data Source

Australian Energy Market Operator (AEMO),
[Actual Operational Demand - Half Hourly](https://nemweb.com.au/Reports/Archive/Operational_Demand/ACTUAL_HH/).

This repository is a personal portfolio project and does not contain student
identifiers, assessment instructions or confidential data.

