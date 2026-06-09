clear all
set more off
version 15.1
set linesize 255
set scheme s1color

* Project: World Bank Human Capital / WDI Machine Learning Project
* File: 05_prediction_model.do
* Purpose: Build prediction models for survival to age 65
* Input: Data/Processed/wdi_human_capital_panel.dta
* Outputs: Model outputs, prediction tables, graphs, and modeling dataset


*------------------------------------------------------------
* 1. Load project setup
*------------------------------------------------------------

do "Scripts/01_setup.do"


*------------------------------------------------------------
* 2. Confirm and create output folders
*------------------------------------------------------------

capture mkdir "$output"
capture mkdir "$logs"
capture mkdir "$tables"
capture mkdir "$graphs"
capture mkdir "$models"
capture mkdir "$processed"

display as text "------------------------------------------------------------"
display as text "Output folders being used:"
display as text "Project folder:    " as result "$project"
display as text "Logs folder:       " as result "$logs"
display as text "Tables folder:     " as result "$tables"
display as text "Graphs folder:     " as result "$graphs"
display as text "Models folder:     " as result "$models"
display as text "Processed folder:  " as result "$processed"
display as text "------------------------------------------------------------"


*------------------------------------------------------------
* 3. Start log file
*------------------------------------------------------------

capture log close
log using "$logs/05_prediction_model.log", replace text

display as text "======================================================"
display as text "Running 05_prediction_model.do"
display as text "Prediction model for survival to age 65"
display as text "======================================================"

display as text "Log file location:"
display as result "$logs/05_prediction_model.log"


*------------------------------------------------------------
* 4. Confirm cleaned dataset exists
*------------------------------------------------------------

capture confirm file "$processed/wdi_human_capital_panel.dta"

if _rc {
    display as error "ERROR: Cleaned panel dataset not found."
    display as error "Expected file:"
    display as error "$processed/wdi_human_capital_panel.dta"
    display as error "Please run 02_import_clean_wdi.do first."
    log close
    exit 601
}

use "$processed/wdi_human_capital_panel.dta", clear

display as text "Cleaned panel dataset loaded successfully."

describe
count


*------------------------------------------------------------
* 5. Define model variables using actual cleaned-data names
*------------------------------------------------------------

global yvar surv65

global predictors ///
    log_gdppc ///
    log_healthexppc ///
    educ_gdp ///
    electricity ///
    urban_share ///
    fertility ///
    internet ///
    unemployment ///
    sec_enroll_g

display as text "Response variable:"
display as result "$yvar"

display as text "Predictor variables:"
display as result "$predictors"


*------------------------------------------------------------
* 6. Confirm required variables exist
*------------------------------------------------------------

foreach v of varlist $yvar $predictors {
    capture confirm variable `v'
    if _rc {
        display as error "ERROR: Required variable `v' not found."
        display as error "Check variable names in the cleaned dataset."
        log close
        exit 111
    }
}

capture confirm variable countrycode
if _rc {
    display as error "ERROR: countrycode not found."
    log close
    exit 111
}

capture confirm variable countryname
if _rc {
    display as error "ERROR: countryname not found."
    log close
    exit 111
}

capture confirm variable year
if _rc {
    display as error "ERROR: year not found."
    log close
    exit 111
}


*------------------------------------------------------------
* 7. Keep modeling variables and complete cases
*------------------------------------------------------------

keep countrycode countryname country_id year $yvar $predictors

display as text "Observations before complete-case restriction:"
count

egen n_model_vars_available = rownonmiss($yvar $predictors)

gen model_complete = n_model_vars_available == 10

label variable n_model_vars_available "Number of available model variables"
label variable model_complete "Complete case for prediction model"

tab model_complete

keep if model_complete == 1

display as text "Observations after complete-case restriction:"
count

if r(N) < 100 {
    display as error "ERROR: Not enough complete observations for prediction modeling."
    display as error "Complete observations available: " r(N)
    display as error "Consider dropping variables with high missingness."
    log close
    exit 2000
}

display as result "Complete observations available for modeling: " r(N)


*------------------------------------------------------------
* 8. Create train/test split
*------------------------------------------------------------

set seed 20260607

gen random_split = runiform()
gen train = random_split < 0.70

label define trainlbl 0 "Test sample" 1 "Training sample", replace
label values train trainlbl

tab train


*------------------------------------------------------------
* 9. Model 1: baseline economic and health expenditure model
*------------------------------------------------------------

display as text "Running Model 1: baseline economic and health model"

reg surv65 log_gdppc log_healthexppc if train == 1

estimates store model1

predict yhat_m1 if e(sample), xb

replace yhat_m1 = . if train == 1
predict temp_m1 if train == 0, xb
replace yhat_m1 = temp_m1 if train == 0
drop temp_m1

gen error_m1 = surv65 - yhat_m1 if train == 0
gen abs_error_m1 = abs(error_m1) if train == 0
gen sq_error_m1 = error_m1^2 if train == 0

quietly summarize sq_error_m1 if train == 0
local rmse_m1 = sqrt(r(mean))

quietly summarize abs_error_m1 if train == 0
local mae_m1 = r(mean)


*------------------------------------------------------------
* 10. Model 2: full development indicators model
*------------------------------------------------------------

display as text "Running Model 2: full development indicators model"

reg surv65 $predictors if train == 1

estimates store model2

predict yhat_m2 if e(sample), xb

replace yhat_m2 = . if train == 1
predict temp_m2 if train == 0, xb
replace yhat_m2 = temp_m2 if train == 0
drop temp_m2

gen error_m2 = surv65 - yhat_m2 if train == 0
gen abs_error_m2 = abs(error_m2) if train == 0
gen sq_error_m2 = error_m2^2 if train == 0

quietly summarize sq_error_m2 if train == 0
local rmse_m2 = sqrt(r(mean))

quietly summarize abs_error_m2 if train == 0
local mae_m2 = r(mean)


*------------------------------------------------------------
* 11. Model 3: parsimonious social development model
*------------------------------------------------------------

display as text "Running Model 3: parsimonious model"

reg surv65 log_gdppc log_healthexppc electricity fertility internet sec_enroll_g if train == 1

estimates store model3

predict yhat_m3 if e(sample), xb

replace yhat_m3 = . if train == 1
predict temp_m3 if train == 0, xb
replace yhat_m3 = temp_m3 if train == 0
drop temp_m3

gen error_m3 = surv65 - yhat_m3 if train == 0
gen abs_error_m3 = abs(error_m3) if train == 0
gen sq_error_m3 = error_m3^2 if train == 0

quietly summarize sq_error_m3 if train == 0
local rmse_m3 = sqrt(r(mean))

quietly summarize abs_error_m3 if train == 0
local mae_m3 = r(mean)


*------------------------------------------------------------
* 12. Export model performance to Excel
*------------------------------------------------------------

display as text "Exporting model performance"

putexcel set "$models/model_performance.xlsx", replace

putexcel A1 = "Model" ///
         B1 = "Predictors" ///
         C1 = "RMSE" ///
         D1 = "MAE"

putexcel A2 = "Model 1"
putexcel B2 = "Log GDP per capita + log health expenditure per capita"
putexcel C2 = `rmse_m1'
putexcel D2 = `mae_m1'

putexcel A3 = "Model 2"
putexcel B3 = "Full development indicators"
putexcel C3 = `rmse_m2'
putexcel D3 = `mae_m2'

putexcel A4 = "Model 3"
putexcel B4 = "Parsimonious social development model"
putexcel C4 = `rmse_m3'
putexcel D4 = `mae_m3'

display as result "Saved:"
display as result "$models/model_performance.xlsx"


*------------------------------------------------------------
* 13. Export regression coefficient tables
*------------------------------------------------------------

display as text "Exporting coefficient tables"

estimates restore model1
matrix b1 = e(b)'
putexcel set "$models/model1_coefficients.xlsx", replace
putexcel A1 = matrix(b1), names

estimates restore model2
matrix b2 = e(b)'
putexcel set "$models/model2_coefficients.xlsx", replace
putexcel A1 = matrix(b2), names

estimates restore model3
matrix b3 = e(b)'
putexcel set "$models/model3_coefficients.xlsx", replace
putexcel A1 = matrix(b3), names

capture which esttab

if !_rc {
    esttab model1 model2 model3 using "$models/regression_models.rtf", replace ///
        se r2 ar2 label ///
        title("Prediction models for survival to age 65")
}


*------------------------------------------------------------
* 14. Export detailed regression parameter table
*------------------------------------------------------------

display as text "Exporting detailed regression parameter table"

tempname regout
tempfile regression_parameters

postfile `regout' ///
    str20 model ///
    str40 parameter ///
    double coefficient standard_error t_stat p_value ci_lower ci_upper ///
    double n_obs r_squared adj_r_squared rmse mae ///
    using `regression_parameters', replace


*------------------------------
* Model 1 parameters
*------------------------------

estimates restore model1

local n_obs = e(N)
local r2 = e(r2)
local ar2 = e(r2_a)

foreach v in log_gdppc log_healthexppc _cons {

    local b  = _b[`v']
    local se = _se[`v']
    local t  = `b' / `se'
    local p  = 2 * ttail(e(df_r), abs(`t'))
    local ll = `b' - invttail(e(df_r), 0.025) * `se'
    local ul = `b' + invttail(e(df_r), 0.025) * `se'

    post `regout' ///
        ("Model 1") ///
        ("`v'") ///
        (`b') ///
        (`se') ///
        (`t') ///
        (`p') ///
        (`ll') ///
        (`ul') ///
        (`n_obs') ///
        (`r2') ///
        (`ar2') ///
        (`rmse_m1') ///
        (`mae_m1')
}


*------------------------------
* Model 2 parameters
*------------------------------

estimates restore model2

local n_obs = e(N)
local r2 = e(r2)
local ar2 = e(r2_a)

foreach v in log_gdppc log_healthexppc educ_gdp electricity urban_share fertility internet unemployment sec_enroll_g _cons {

    local b  = _b[`v']
    local se = _se[`v']
    local t  = `b' / `se'
    local p  = 2 * ttail(e(df_r), abs(`t'))
    local ll = `b' - invttail(e(df_r), 0.025) * `se'
    local ul = `b' + invttail(e(df_r), 0.025) * `se'

    post `regout' ///
        ("Model 2") ///
        ("`v'") ///
        (`b') ///
        (`se') ///
        (`t') ///
        (`p') ///
        (`ll') ///
        (`ul') ///
        (`n_obs') ///
        (`r2') ///
        (`ar2') ///
        (`rmse_m2') ///
        (`mae_m2')
}


*------------------------------
* Model 3 parameters
*------------------------------

estimates restore model3

local n_obs = e(N)
local r2 = e(r2)
local ar2 = e(r2_a)

foreach v in log_gdppc log_healthexppc electricity fertility internet sec_enroll_g _cons {

    local b  = _b[`v']
    local se = _se[`v']
    local t  = `b' / `se'
    local p  = 2 * ttail(e(df_r), abs(`t'))
    local ll = `b' - invttail(e(df_r), 0.025) * `se'
    local ul = `b' + invttail(e(df_r), 0.025) * `se'

    post `regout' ///
        ("Model 3") ///
        ("`v'") ///
        (`b') ///
        (`se') ///
        (`t') ///
        (`p') ///
        (`ll') ///
        (`ul') ///
        (`n_obs') ///
        (`r2') ///
        (`ar2') ///
        (`rmse_m3') ///
        (`mae_m3')
}

postclose `regout'


preserve

    use `regression_parameters', clear

    label variable model          "Model"
    label variable parameter      "Parameter"
    label variable coefficient    "Coefficient"
    label variable standard_error "Standard error"
    label variable t_stat         "t statistic"
    label variable p_value        "p-value"
    label variable ci_lower       "95% CI lower"
    label variable ci_upper       "95% CI upper"
    label variable n_obs          "Training observations"
    label variable r_squared      "R-squared"
    label variable adj_r_squared  "Adjusted R-squared"
    label variable rmse           "Test RMSE"
    label variable mae            "Test MAE"

    export excel using "$models/regression_parameter_table.xlsx", ///
        firstrow(varlabels) replace

    export delimited using "$models/regression_parameter_table.csv", replace

restore

display as result "Saved:"
display as result "$models/regression_parameter_table.xlsx"
display as result "$models/regression_parameter_table.csv"

*------------------------------------------------------------
* 15. Actual vs predicted chart
*------------------------------------------------------------

display as text "Creating actual vs predicted chart"

twoway ///
    (scatter surv65 yhat_m2 if train == 0, msize(vsmall)) ///
    (lfit surv65 yhat_m2 if train == 0), ///
    title("Actual vs predicted survival to age 65") ///
    subtitle("Test sample, full model") ///
    xtitle("Predicted survival to age 65") ///
    ytitle("Actual survival to age 65") ///
    legend(order(1 "Country-year observations" 2 "Fitted line") position(6)) ///
    graphregion(color(white)) ///
    plotregion(color(white))

graph export "$graphs/23_actual_vs_predicted_full_model.png", replace width(2400)

display as result "Graph saved:"
display as result "$graphs/23_actual_vs_predicted_full_model.png"


*------------------------------------------------------------
* 16. Prediction error distribution
*------------------------------------------------------------

display as text "Creating prediction error distribution chart"

histogram error_m2 if train == 0, ///
    title("Prediction error distribution") ///
    subtitle("Test sample, full model") ///
    xtitle("Prediction error") ///
    ytitle("Frequency") ///
    graphregion(color(white)) ///
    plotregion(color(white))

graph export "$graphs/24_prediction_error_distribution.png", replace width(2400)

display as result "Graph saved:"
display as result "$graphs/24_prediction_error_distribution.png"


*------------------------------------------------------------
* 17. Compare model performance visually
*------------------------------------------------------------

preserve

    clear
    set obs 3

    gen model = ""
    gen rmse = .
    gen mae = .

    replace model = "Model 1" in 1
    replace model = "Model 2" in 2
    replace model = "Model 3" in 3

    replace rmse = `rmse_m1' in 1
    replace rmse = `rmse_m2' in 2
    replace rmse = `rmse_m3' in 3

    replace mae = `mae_m1' in 1
    replace mae = `mae_m2' in 2
    replace mae = `mae_m3' in 3

    graph bar rmse mae, over(model) ///
        title("Prediction model performance") ///
        subtitle("Lower RMSE and MAE indicate better prediction") ///
        ytitle("Prediction error") ///
        legend(order(1 "RMSE" 2 "MAE") rows(1) position(6)) ///
        graphregion(color(white)) ///
        plotregion(color(white))

    graph export "$graphs/25_model_performance_comparison.png", replace width(2400)

    export excel using "$models/model_performance_long.xlsx", firstrow(variables) replace

restore

display as result "Graph saved:"
display as result "$graphs/25_model_performance_comparison.png"

display as result "Saved:"
display as result "$models/model_performance_long.xlsx"


*------------------------------------------------------------
* 18. Export scored prediction sample
*------------------------------------------------------------

display as text "Exporting prediction sample"

gen sample_type = ""
replace sample_type = "Training sample" if train == 1
replace sample_type = "Test sample" if train == 0

export excel countryname countrycode year surv65 ///
    yhat_m1 yhat_m2 yhat_m3 error_m1 error_m2 error_m3 sample_type ///
    using "$models/test_sample_predictions.xlsx", firstrow(variables) replace

display as result "Saved:"
display as result "$models/test_sample_predictions.xlsx"


*------------------------------------------------------------
* 19. Create latest-year prediction table
*------------------------------------------------------------

preserve

    quietly summarize year
    local latest = r(max)

    keep if year == `latest'

    reg surv65 $predictors

    predict predicted_latest, xb

    gen prediction_gap = surv65 - predicted_latest

    keep countryname countrycode year surv65 predicted_latest prediction_gap ///
         log_gdppc log_healthexppc educ_gdp electricity urban_share ///
         fertility internet unemployment sec_enroll_g

    gsort -prediction_gap

    export excel using "$models/latest_year_prediction_gaps.xlsx", firstrow(variables) replace

restore

display as result "Saved:"
display as result "$models/latest_year_prediction_gaps.xlsx"


*------------------------------------------------------------
* 20. Save modeling dataset
*------------------------------------------------------------

save "$processed/wdi_prediction_model_dataset.dta", replace

display as result "Saved:"
display as result "$processed/wdi_prediction_model_dataset.dta"


*------------------------------------------------------------
* 21. Display final model performance
*------------------------------------------------------------

display as text "======================================================"
display as text "Prediction model performance on test sample"
display as text "======================================================"
display as text "Model 1 RMSE: " %9.3f `rmse_m1'
display as text "Model 1 MAE:  " %9.3f `mae_m1'
display as text "------------------------------------------------------"
display as text "Model 2 RMSE: " %9.3f `rmse_m2'
display as text "Model 2 MAE:  " %9.3f `mae_m2'
display as text "------------------------------------------------------"
display as text "Model 3 RMSE: " %9.3f `rmse_m3'
display as text "Model 3 MAE:  " %9.3f `mae_m3'
display as text "======================================================"


*------------------------------------------------------------
* 22. Show directory contents for confirmation
*------------------------------------------------------------

display as text "------------------------------------------------------------"
display as text "Files currently in Logs folder:"
dir "$logs"

display as text "------------------------------------------------------------"
display as text "Files currently in Models folder:"
dir "$models"

display as text "------------------------------------------------------------"
display as text "Files currently in Graphs folder:"
dir "$graphs"

display as text "------------------------------------------------------------"
display as text "Files currently in Processed folder:"
dir "$processed"


*------------------------------------------------------------
* 23. Close log
*------------------------------------------------------------

display as text "======================================================"
display as result "05_prediction_model.do completed successfully"
display as text "Model outputs saved in:"
display as result "$models"
display as text "Graph outputs saved in:"
display as result "$graphs"
display as text "======================================================"

log close
