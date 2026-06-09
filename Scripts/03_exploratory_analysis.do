clear all
set more off
version 15.1

* Project: World Bank Human Capital / WDI Machine Learning Project
* File: 03_exploratory_analysis.do
* Purpose: Exploratory analysis of cleaned WDI human capital panel data
* Input: Data/Processed/wdi_human_capital_panel.dta
* Outputs: Logs, tables, graphs, and EDA-ready dataset


*------------------------------------------------------------
* 1. Load project setup
*------------------------------------------------------------

do "C:/Users/craig/OneDrive/Desktop/WorldBank_Human_Capital_Stata/Scripts/01_setup.do"


*------------------------------------------------------------
* 2. Confirm and create output folders
*------------------------------------------------------------

capture mkdir "$output"
capture mkdir "$logs"
capture mkdir "$tables"
capture mkdir "$graphs"
capture mkdir "$processed"

display as text "------------------------------------------------------------"
display as text "Output folders being used:"
display as text "Project folder:    " as result "$project"
display as text "Logs folder:       " as result "$logs"
display as text "Tables folder:     " as result "$tables"
display as text "Graphs folder:     " as result "$graphs"
display as text "Processed folder:  " as result "$processed"
display as text "------------------------------------------------------------"


*------------------------------------------------------------
* 3. Start log file
*------------------------------------------------------------

capture log close
log using "$logs/03_exploratory_analysis.log", replace text

display as text "------------------------------------------------------------"
display as text "Starting 03_exploratory_analysis.do"
display as text "------------------------------------------------------------"

display as text "Log file location:"
display as result "$logs/03_exploratory_analysis.log"


*------------------------------------------------------------
* 4. Load cleaned panel dataset
*------------------------------------------------------------

use "$processed/wdi_human_capital_panel.dta", clear

display as text "Cleaned WDI panel dataset loaded."

describe
count


*------------------------------------------------------------
* 5. Define analysis variables
*------------------------------------------------------------

global yvar surv65

global xvars ///
    gdppc ///
    healthexppc ///
    educ_gdp ///
    electricity ///
    urban_share ///
    fertility ///
    internet ///
    unemployment ///
    sec_enroll_g ///
    log_gdppc ///
    log_healthexppc

global xvars_extra ///
    gdppc_ppp_k ///
    healthexppc_ppp ///
    educ_govexp ///
    sec_enroll_n ///
    log_gdppc_ppp_k ///
    log_healthexppc_ppp

global eda_vars $yvar $xvars $xvars_extra


*------------------------------------------------------------
* 6. Basic dataset checks
*------------------------------------------------------------

display as text "Panel structure:"
xtset

display as text "Year coverage:"
tab year

display as text "Country count:"
egen tag_country = tag(countrycode)
count if tag_country == 1
drop tag_country

display as text "Response variable summary:"
summarize surv65, detail


*------------------------------------------------------------
* 7. Create summary statistics table
*------------------------------------------------------------

tempname posthandle
tempfile summary_stats

postfile `posthandle' ///
    str30 variable ///
    double n mean sd min p25 median p75 max ///
    using `summary_stats', replace

foreach var of global eda_vars {

    quietly summarize `var', detail

    post `posthandle' ///
        ("`var'") ///
        (r(N)) ///
        (r(mean)) ///
        (r(sd)) ///
        (r(min)) ///
        (r(p25)) ///
        (r(p50)) ///
        (r(p75)) ///
        (r(max))
}

postclose `posthandle'

preserve
    use `summary_stats', clear

    label variable variable "Variable"
    label variable n        "Non-missing observations"
    label variable mean     "Mean"
    label variable sd       "Standard deviation"
    label variable min      "Minimum"
    label variable p25      "25th percentile"
    label variable median   "Median"
    label variable p75      "75th percentile"
    label variable max      "Maximum"

    export delimited using "$tables/summary_statistics.csv", replace
restore

display as result "Summary statistics saved to:"
display as result "$tables/summary_statistics.csv"


*------------------------------------------------------------
* 8. Create missingness summary table
*------------------------------------------------------------

tempname misshandle
tempfile missing_stats

postfile `misshandle' ///
    str30 variable ///
    double total_obs nonmissing missing missing_percent ///
    using `missing_stats', replace

quietly count
local total = r(N)

foreach var of global eda_vars {

    quietly count if !missing(`var')
    local nonmiss = r(N)

    local miss = `total' - `nonmiss'
    local misspct = 100 * `miss' / `total'

    post `misshandle' ///
        ("`var'") ///
        (`total') ///
        (`nonmiss') ///
        (`miss') ///
        (`misspct')
}

postclose `misshandle'

preserve
    use `missing_stats', clear

    label variable variable        "Variable"
    label variable total_obs       "Total observations"
    label variable nonmissing      "Non-missing observations"
    label variable missing         "Missing observations"
    label variable missing_percent "Missing percent"

    export delimited using "$tables/missingness_summary.csv", replace
restore

display as result "Missingness summary saved to:"
display as result "$tables/missingness_summary.csv"


*------------------------------------------------------------
* 9. Country-year coverage table
*------------------------------------------------------------

preserve

    keep countrycode countryname year surv65 complete_main n_predictors_available

    bysort countrycode countryname: egen min_year = min(year)
    bysort countrycode countryname: egen max_year = max(year)
    bysort countrycode countryname: egen n_years  = count(year)
    bysort countrycode countryname: egen mean_predictors_available = mean(n_predictors_available)

    bysort countrycode countryname: egen n_complete_main = total(complete_main)

    keep countrycode countryname min_year max_year n_years ///
         n_complete_main mean_predictors_available

    duplicates drop

    sort countryname

    export delimited using "$tables/country_year_coverage.csv", replace

restore

display as result "Country-year coverage table saved to:"
display as result "$tables/country_year_coverage.csv"


*------------------------------------------------------------
* 10. Correlation matrix
*------------------------------------------------------------

display as text "Pairwise correlation matrix:"
pwcorr $yvar $xvars, sig obs

preserve

    keep $yvar $xvars

    corr $yvar $xvars

    matrix C = r(C)

    clear
    svmat C, names(col)

    gen variable = ""

    local i = 1
    foreach var in $yvar $xvars {
        replace variable = "`var'" in `i'
        local i = `i' + 1
    }

    order variable

    export delimited using "$tables/correlation_matrix.csv", replace

restore

display as result "Correlation matrix saved to:"
display as result "$tables/correlation_matrix.csv"


*------------------------------------------------------------
* 11. Distribution of response variable
*------------------------------------------------------------

histogram surv65, ///
    percent ///
    title("Distribution of survival to age 65") ///
    xtitle("Survival to age 65, average of female and male (%)") ///
    ytitle("Percent")

graph export "$graphs/01_hist_surv65.png", replace width(2000)

display as result "Graph saved:"
display as result "$graphs/01_hist_surv65.png"


*------------------------------------------------------------
* 12. Average survival to age 65 over time
*------------------------------------------------------------

preserve

    collapse (mean) surv65, by(year)

    twoway line surv65 year, ///
        title("Average survival to age 65 over time") ///
        xtitle("Year") ///
        ytitle("Survival to age 65 (%)")

    graph export "$graphs/02_surv65_trend_global.png", replace width(2000)

restore

display as result "Graph saved:"
display as result "$graphs/02_surv65_trend_global.png"


*------------------------------------------------------------
* 13. Trends in selected predictors over time
*------------------------------------------------------------

preserve

    collapse ///
        (mean) gdppc healthexppc electricity internet fertility unemployment, ///
        by(year)

    twoway line gdppc year, ///
        title("Average GDP per capita over time") ///
        xtitle("Year") ///
        ytitle("GDP per capita, current US$")

    graph export "$graphs/03_gdppc_trend_global.png", replace width(2000)

    display as result "Graph saved:"
    display as result "$graphs/03_gdppc_trend_global.png"


    twoway line healthexppc year, ///
        title("Average health expenditure per capita over time") ///
        xtitle("Year") ///
        ytitle("Health expenditure per capita, current US$")

    graph export "$graphs/04_health_exp_trend_global.png", replace width(2000)

    display as result "Graph saved:"
    display as result "$graphs/04_health_exp_trend_global.png"


    twoway line electricity year, ///
        title("Average access to electricity over time") ///
        xtitle("Year") ///
        ytitle("Access to electricity (% of population)")

    graph export "$graphs/05_electricity_trend_global.png", replace width(2000)

    display as result "Graph saved:"
    display as result "$graphs/05_electricity_trend_global.png"


    twoway line internet year, ///
        title("Average internet use over time") ///
        xtitle("Year") ///
        ytitle("Individuals using Internet (% of population)")

    graph export "$graphs/06_internet_trend_global.png", replace width(2000)

    display as result "Graph saved:"
    display as result "$graphs/06_internet_trend_global.png"


    twoway line fertility year, ///
        title("Average fertility rate over time") ///
        xtitle("Year") ///
        ytitle("Births per woman")

    graph export "$graphs/07_fertility_trend_global.png", replace width(2000)

    display as result "Graph saved:"
    display as result "$graphs/07_fertility_trend_global.png"


    twoway line unemployment year, ///
        title("Average unemployment rate over time") ///
        xtitle("Year") ///
        ytitle("Unemployment rate (%)")

    graph export "$graphs/08_unemployment_trend_global.png", replace width(2000)

    display as result "Graph saved:"
    display as result "$graphs/08_unemployment_trend_global.png"

restore


*------------------------------------------------------------
* 14. Scatter plots against response variable
*------------------------------------------------------------

twoway scatter surv65 log_gdppc, ///
    title("Survival to age 65 and log GDP per capita") ///
    xtitle("Log GDP per capita") ///
    ytitle("Survival to age 65 (%)")

graph export "$graphs/09_scatter_surv65_log_gdppc.png", replace width(2000)

display as result "Graph saved:"
display as result "$graphs/09_scatter_surv65_log_gdppc.png"


twoway scatter surv65 log_healthexppc, ///
    title("Survival to age 65 and log health expenditure per capita") ///
    xtitle("Log health expenditure per capita") ///
    ytitle("Survival to age 65 (%)")

graph export "$graphs/10_scatter_surv65_log_health.png", replace width(2000)

display as result "Graph saved:"
display as result "$graphs/10_scatter_surv65_log_health.png"


twoway scatter surv65 fertility, ///
    title("Survival to age 65 and fertility rate") ///
    xtitle("Fertility rate, births per woman") ///
    ytitle("Survival to age 65 (%)")

graph export "$graphs/11_scatter_surv65_fertility.png", replace width(2000)

display as result "Graph saved:"
display as result "$graphs/11_scatter_surv65_fertility.png"


twoway scatter surv65 internet, ///
    title("Survival to age 65 and internet use") ///
    xtitle("Individuals using Internet (% of population)") ///
    ytitle("Survival to age 65 (%)")

graph export "$graphs/12_scatter_surv65_internet.png", replace width(2000)

display as result "Graph saved:"
display as result "$graphs/12_scatter_surv65_internet.png"


twoway scatter surv65 electricity, ///
    title("Survival to age 65 and access to electricity") ///
    xtitle("Access to electricity (% of population)") ///
    ytitle("Survival to age 65 (%)")

graph export "$graphs/13_scatter_surv65_electricity.png", replace width(2000)

display as result "Graph saved:"
display as result "$graphs/13_scatter_surv65_electricity.png"


*------------------------------------------------------------
* 15. Scatter plots with fitted lines
*------------------------------------------------------------

twoway ///
    (scatter surv65 log_gdppc) ///
    (lfit surv65 log_gdppc), ///
    title("Survival to age 65 and log GDP per capita") ///
    xtitle("Log GDP per capita") ///
    ytitle("Survival to age 65 (%)") ///
    legend(order(1 "Country-year observations" 2 "Linear fit"))

graph export "$graphs/14_fit_surv65_log_gdppc.png", replace width(2000)

display as result "Graph saved:"
display as result "$graphs/14_fit_surv65_log_gdppc.png"


twoway ///
    (scatter surv65 log_healthexppc) ///
    (lfit surv65 log_healthexppc), ///
    title("Survival to age 65 and log health expenditure") ///
    xtitle("Log health expenditure per capita") ///
    ytitle("Survival to age 65 (%)") ///
    legend(order(1 "Country-year observations" 2 "Linear fit"))

graph export "$graphs/15_fit_surv65_log_health.png", replace width(2000)

display as result "Graph saved:"
display as result "$graphs/15_fit_surv65_log_health.png"


twoway ///
    (scatter surv65 fertility) ///
    (lfit surv65 fertility), ///
    title("Survival to age 65 and fertility rate") ///
    xtitle("Fertility rate, births per woman") ///
    ytitle("Survival to age 65 (%)") ///
    legend(order(1 "Country-year observations" 2 "Linear fit"))

graph export "$graphs/16_fit_surv65_fertility.png", replace width(2000)

display as result "Graph saved:"
display as result "$graphs/16_fit_surv65_fertility.png"


*------------------------------------------------------------
* 16. Compare survival by income proxy groups
*------------------------------------------------------------

capture drop gdppc_quartile
xtile gdppc_quartile = log_gdppc, nq(4)

label define gdppc_q ///
    1 "Lowest GDP pc quartile" ///
    2 "Second GDP pc quartile" ///
    3 "Third GDP pc quartile" ///
    4 "Highest GDP pc quartile", replace

label values gdppc_quartile gdppc_q

graph box surv65, ///
    over(gdppc_quartile) ///
    title("Survival to age 65 by GDP per capita quartile") ///
    ytitle("Survival to age 65 (%)")

graph export "$graphs/17_box_surv65_by_gdppc_quartile.png", replace width(2000)

display as result "Graph saved:"
display as result "$graphs/17_box_surv65_by_gdppc_quartile.png"


*------------------------------------------------------------
* 17. Check complete-case sample
*------------------------------------------------------------

display as text "Complete-case sample for main prediction variables:"
tab complete_main

display as text "Summary statistics among complete cases only:"
summarize $yvar $xvars if complete_main == 1

display as text "Countries represented among complete cases:"
egen tag_complete_country = tag(countrycode) if complete_main == 1
count if tag_complete_country == 1
drop tag_complete_country


*------------------------------------------------------------
* 18. Save EDA-ready dataset with GDP quartile
*------------------------------------------------------------

save "$processed/wdi_human_capital_eda.dta", replace

display as result "EDA dataset saved to:"
display as result "$processed/wdi_human_capital_eda.dta"


*------------------------------------------------------------
* 19. Show directory contents for confirmation
*------------------------------------------------------------

display as text "------------------------------------------------------------"
display as text "Files currently in Logs folder:"
dir "$logs"

display as text "------------------------------------------------------------"
display as text "Files currently in Tables folder:"
dir "$tables"

display as text "------------------------------------------------------------"
display as text "Files currently in Graphs folder:"
dir "$graphs"

display as text "------------------------------------------------------------"
display as text "Files currently in Processed folder:"
dir "$processed"


*------------------------------------------------------------
* 20. Close log
*------------------------------------------------------------

display as text "------------------------------------------------------------"
display as result "03_exploratory_analysis.do completed successfully"
display as text "------------------------------------------------------------"

log close
