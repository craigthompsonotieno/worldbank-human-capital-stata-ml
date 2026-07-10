# World Bank Human Capital Machine Learning Project in Stata

This project uses World Bank Development Indicators (WDI) to explore, cluster, and predict human capital outcomes across countries. The main outcome variable is survival to age 65, constructed from female and male survival-to-age-65 indicators.

The analysis is conducted using **Stata 15.1 SE**.

---

## Project Overview

Human capital outcomes are influenced by economic, health, education, infrastructure, demographic, and technology-related factors. This project builds a reproducible Stata workflow to analyze how selected World Bank Development Indicators relate to survival to age 65.

The project includes:

* Data cleaning
* Exploratory data analysis
* K-means clustering
* Prediction modeling
* Regression parameter export
* Model evaluation
* Export of tables, graphs, model outputs, and processed datasets

---

## Research Objective

The main objective of this project is to use World Bank Development Indicators to predict survival to age 65 and identify patterns in country-level human development profiles.

Specifically, the project aims to:

1. Prepare a clean country-year panel dataset from raw WDI data.
2. Explore relationships between survival to age 65 and selected development indicators.
3. Group country-year observations into development profiles using k-means clustering.
4. Build prediction models for survival to age 65.
5. Export regression parameters and model performance results.
6. Evaluate prediction performance using RMSE and MAE.

---

## Response Variable

The response variable is:

* **Survival to age 65**

The raw WDI data contains separate indicators for female and male survival to age 65. In this project, the final response variable is created as the average of the female and male survival indicators.

```stata
egen surv65 = rowmean(surv65_f surv65_m)
```

---

## Predictor Variables

The main predictor variables used in the analysis are:

* GDP per capita
* Current health expenditure per capita
* Government expenditure on education
* Access to electricity
* Urban population share
* Fertility rate
* Internet use
* Unemployment rate
* Secondary school enrollment
* Log GDP per capita
* Log health expenditure per capita

---

## Cleaned Variable Names

The cleaned analysis dataset uses the following variable names:

| Concept                                                       | Variable name         |
| ------------------------------------------------------------- | --------------------- |
| Survival to age 65                                            | `surv65`              |
| Female survival to age 65                                     | `surv65_f`            |
| Male survival to age 65                                       | `surv65_m`            |
| GDP per capita                                                | `gdppc`               |
| Log GDP per capita                                            | `log_gdppc`           |
| GDP per capita, PPP                                           | `gdppc_ppp_k`         |
| Log GDP per capita, PPP                                       | `log_gdppc_ppp_k`     |
| Health expenditure per capita                                 | `healthexppc`         |
| Log health expenditure per capita                             | `log_healthexppc`     |
| Health expenditure per capita, PPP                            | `healthexppc_ppp`     |
| Log health expenditure per capita, PPP                        | `log_healthexppc_ppp` |
| Government education expenditure, % of GDP                    | `educ_gdp`            |
| Government education expenditure, % of government expenditure | `educ_govexp`         |
| Access to electricity                                         | `electricity`         |
| Urban population share                                        | `urban_share`         |
| Fertility rate                                                | `fertility`           |
| Internet use                                                  | `internet`            |
| Unemployment rate                                             | `unemployment`        |
| Secondary school enrollment, gross                            | `sec_enroll_g`        |
| Secondary school enrollment, net                              | `sec_enroll_n`        |

---

## Project Structure

```text
WorldBank_Human_Capital_Stata/
│
├── Data/
│   ├── Raw/
│   └── Processed/
│
├── Output/
│   ├── Graphs/
│   ├── Logs/
│   ├── Models/
│   └── Tables/
│
├── Scripts/
│   ├── 01_setup.do
│   ├── 02_import_clean_wdi.do
│   ├── 03_exploratory_analysis.do
│   ├── 04_clustering.do
│   └── 05_prediction_model.do
│
├── README.md
└── .gitignore
```

---

## Directory Setup

The project uses a relative directory approach.

Instead of hardcoding the full local path inside every script, the user only needs to set the working directory to the main project folder before running the scripts.

The setup script uses the current working directory as the project root:

```stata
global project "`c(pwd)'"
```

This makes the project easier to move between computers and easier to reproduce from GitHub.

---

## Scripts

### 01_setup.do

This script defines the project folder paths and creates the required folders.

It sets paths for:

* Raw data
* Processed data
* Graph outputs
* Log files
* Model outputs
* Tables
* Scripts

This script should be run first. It is also called at the start of the other scripts to make sure all folder paths are available.

---

### 02_import_clean_wdi.do

This script imports and prepares the WDI data.

Main tasks:

* Imports the raw WDI wide-format CSV file.
* Selects the relevant indicators.
* Renames metadata and year columns.
* Reshapes the data from wide format to long format.
* Reshapes the data into a country-year panel.
* Creates the survival-to-age-65 response variable.
* Creates log-transformed variables.
* Restricts the dataset to the preferred analysis years.
* Saves the cleaned panel dataset.

Main output:

```text
Data/Processed/wdi_human_capital_panel.dta
```

---

### 03_exploratory_analysis.do

This script performs exploratory data analysis.

Main tasks:

* Loads the cleaned panel dataset.
* Produces summary statistics.
* Checks missingness.
* Creates a country-year coverage table.
* Produces a correlation matrix.
* Creates exploratory graphs.
* Saves an EDA-ready dataset.

Main outputs:

```text
Output/Tables/summary_statistics.csv
Output/Tables/missingness_summary.csv
Output/Tables/correlation_matrix.csv
Output/Tables/country_year_coverage.csv
Data/Processed/wdi_human_capital_eda.dta
```

Example graph outputs:

```text
Output/Graphs/01_hist_surv65.png
Output/Graphs/02_surv65_trend_global.png
Output/Graphs/09_scatter_surv65_log_gdppc.png
Output/Graphs/17_box_surv65_by_gdppc_quartile.png
```

---

### 04_clustering.do

This script applies k-means clustering to country-year observations.

Main tasks:

* Loads the EDA-ready dataset.
* Selects clustering variables.
* Keeps complete observations for clustering.
* Standardizes clustering variables using z-scores.
* Runs k-means clustering for 3, 4, and 5 clusters.
* Exports cluster summary tables.
* Creates cluster size graphs and scatter plots.
* Saves a clustered dataset.

Main outputs:

```text
Output/Tables/cluster_summary_k3.csv
Output/Tables/cluster_summary_k4.csv
Output/Tables/cluster_summary_k5.csv
Output/Tables/country_latest_clusters.csv
Data/Processed/wdi_human_capital_clustered.dta
```

Example graph outputs:

```text
Output/Graphs/18_cluster_size_k3.png
Output/Graphs/19_cluster_size_k4.png
Output/Graphs/20_cluster_size_k5.png
Output/Graphs/21_clusters_k3_surv65_log_gdppc.png
Output/Graphs/22_clusters_k3_surv65_log_health.png
```

---

### 05_prediction_model.do

This script builds and evaluates prediction models for survival to age 65.

Main tasks:

* Loads the cleaned panel dataset.
* Defines the response and predictor variables.
* Keeps complete observations for modeling.
* Creates a 70/30 training-test split.
* Fits three linear prediction models.
* Evaluates model performance using RMSE and MAE.
* Exports model performance tables.
* Exports detailed regression parameter tables.
* Exports regression coefficient tables.
* Creates actual-versus-predicted and prediction-error graphs.
* Saves the modeling dataset.

The three models are:

#### Model 1: Baseline economic and health model

Predictors:

* Log GDP per capita
* Log health expenditure per capita

#### Model 2: Full development indicators model

Predictors:

* Log GDP per capita
* Log health expenditure per capita
* Government education expenditure
* Access to electricity
* Urban population share
* Fertility rate
* Internet use
* Unemployment rate
* Secondary school enrollment

#### Model 3: Parsimonious social development model

Predictors:

* Log GDP per capita
* Log health expenditure per capita
* Access to electricity
* Fertility rate
* Internet use
* Secondary school enrollment

Main outputs:

```text
Output/Models/model_performance.xlsx
Output/Models/model1_coefficients.xlsx
Output/Models/model2_coefficients.xlsx
Output/Models/model3_coefficients.xlsx
Output/Models/regression_parameter_table.xlsx
Output/Models/regression_parameter_table.csv
Output/Models/test_sample_predictions.xlsx
Output/Models/latest_year_prediction_gaps.xlsx
Data/Processed/wdi_prediction_model_dataset.dta
```

Example graph outputs:

```text
Output/Graphs/23_actual_vs_predicted_full_model.png
Output/Graphs/24_prediction_error_distribution.png
Output/Graphs/25_model_performance_comparison.png
```

---

## Regression Parameter Table

The prediction script exports a detailed regression parameter table for the three models.

The table includes:

* Model name
* Parameter name
* Coefficient
* Standard error
* t-statistic
* p-value
* 95% confidence interval lower bound
* 95% confidence interval upper bound
* Number of training observations
* R-squared
* Adjusted R-squared
* Test RMSE
* Test MAE

Main regression parameter outputs:

```text
Output/Models/regression_parameter_table.xlsx
Output/Models/regression_parameter_table.csv
```

This table is useful for reporting the estimated model parameters and comparing the three prediction models.

---

## Prediction Outputs

The prediction script also exports test-sample predictions and latest-year prediction gaps.

Main prediction outputs:

```text
Output/Models/test_sample_predictions.xlsx
Output/Models/latest_year_prediction_gaps.xlsx
```

The test-sample prediction file includes:

* Country name
* Country code
* Year
* Actual survival to age 65
* Predicted survival to age 65 from each model
* Prediction errors
* Training/test sample label

The latest-year prediction gap table includes:

* Country name
* Country code
* Year
* Actual survival to age 65
* Predicted survival to age 65
* Prediction gap
* Selected predictor variables

---

## Methods Used

The project applies the following methods:

* Data cleaning
* Data reshaping
* Panel data preparation
* Missingness checks
* Descriptive statistics
* Correlation analysis
* Data visualization
* K-means clustering
* Train/test split
* Linear regression prediction models
* Model parameter export
* Model evaluation using RMSE and MAE

---

## Software Requirements

This project was developed using:

```text
Stata 15.1 SE
```

Optional Stata package:

```stata
esttab
```

The project runs without `esttab`, but if it is installed, the prediction script also exports a formatted regression table.

---

## How to Run the Project

There is no `run_all` script in this project. The scripts are designed to be run manually, one by one, in the correct order.

First, set the working directory to the main project folder.

Example:

```stata
cd "C:/Users/craig/OneDrive/Desktop/WorldBank_Human_Capital_Stata"
```

Then run the scripts in order using relative paths:

```stata
do "Scripts/01_setup.do"

do "Scripts/02_import_clean_wdi.do"

do "Scripts/03_exploratory_analysis.do"

do "Scripts/04_clustering.do"

do "Scripts/05_prediction_model.do"
```

If the project is moved to another computer or folder, only the `cd` command needs to be updated. The scripts themselves can continue using relative paths.

---

## Data Notes

The raw data files are not included in this repository if `Data/Raw/` is listed in `.gitignore`.

To reproduce the analysis, place the required raw WDI files in:

```text
Data/Raw/
```

Expected raw files:

```text
WB_WDI_WIDEF.csv
WB_WDI_DATADICT.csv
```

Then run the scripts in order.

---

## GitHub Data Policy

The `.gitignore` file is configured to exclude raw data but keep processed data.

Raw data is ignored because:

* Raw data files can be large.
* Raw files may be updated or downloaded separately.
* The project can be reproduced by placing the raw WDI files in `Data/Raw/`.

Processed data is included because:

* It allows users to inspect the cleaned analysis-ready datasets.
* It makes the project easier to review on GitHub.
* It supports reproducibility of the exploratory, clustering, and prediction stages.

Recommended ignored folders/files:

```text
Data/Raw/
Output/Logs/
*.tmp
*.bak
*.smcl
*.stswp
*.gph
Thumbs.db
Desktop.ini
~$*.xlsx
```

Recommended tracked folders/files:

```text
Data/Processed/
Output/Graphs/
Output/Models/
Output/Tables/
Scripts/
README.md
.gitignore
```

---

## Key Outputs

The workflow produces:

* Cleaned WDI country-year panel dataset
* Summary statistics table
* Missingness summary table
* Correlation matrix
* Country-year coverage table
* Exploratory graphs
* Cluster summary tables
* Country latest cluster assignment table
* Cluster assignment dataset
* Prediction model performance table
* Regression coefficient tables
* Detailed regression parameter table
* Test-sample predictions
* Latest-year prediction gaps
* Actual-versus-predicted graph
* Prediction error distribution graph
* Model performance comparison graph

---

## Interpretation Guide

The exploratory analysis helps identify broad relationships between survival to age 65 and development indicators.

The clustering analysis groups country-year observations into profiles based on health, economic, education, infrastructure, demographic, and technology indicators.

The prediction models estimate how well selected WDI indicators can predict survival to age 65.

Model performance is assessed using:

* **RMSE**: Root Mean Squared Error
* **MAE**: Mean Absolute Error

Lower RMSE and MAE values indicate better prediction performance.

The regression parameter table helps interpret the direction, size, and statistical significance of the predictors in each model.

---

## Limitations

This project is intended as an applied data science and machine learning workflow using Stata.

Some limitations include:

* The analysis uses complete-case observations for modeling and clustering.
* Missing data may reduce the available sample.
* Linear models are used for prediction, so nonlinear relationships may not be fully captured.
* The clustering results depend on the selected variables and number of clusters.
* The response variable is created as the average of female and male survival to age 65 rather than using a single total survival indicator.
* The train/test split is random and may produce slightly different results if the seed or sample changes.

---

## Future Improvements

Possible improvements include:

* Testing alternative prediction models.
* Comparing results across income groups or regions.
* Adding fixed-effects models.
* Adding cross-validation.
* Exploring imputation for missing values.
* Comparing different cluster solutions more formally.
* Creating a final dashboard or summary report.
* Adding more advanced machine learning methods in software that supports broader ML workflows.

---

## Author

Craig Thompson Otieno

---

## Repository Description

Machine learning analysis of World Bank Development Indicators using Stata 15.1 SE to explore, cluster, and predict survival to age 65.

## License and Data Attribution

### Source code

The original Stata scripts, documentation and analytical workflow in this repository are licensed under the MIT License. See the [LICENSE](LICENSE) file for details.

Copyright (c) 2026 Craig Thompson Omondi Otieno.

### World Bank data

The MIT License applies only to the original code and documentation created for this project. It does not apply to World Bank datasets or other third-party data.

This project uses indicators from the World Bank's World Development Indicators database. Users should consult the metadata and licensing terms for each indicator before reusing or redistributing the underlying data.

Suggested attribution:

> World Bank. World Development Indicators. Data accessed and processed for the World Bank Human Capital Machine Learning Project.

### Disclaimer

The findings, interpretations and conclusions presented in this repository are those of the author and do not represent the views or endorsement of the World Bank or its data providers.
