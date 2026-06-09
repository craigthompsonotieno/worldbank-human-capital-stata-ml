/********************************************************************
  Project: World Bank Human Capital / WDI Machine Learning Project
  File:    02_import_clean_wdi.do
  Purpose: Import, clean, reshape, and prepare WDI data for analysis.

  Input:
      Data/Raw/WB_WDI_WIDEF.csv

  Output:
      Data/Processed/wdi_human_capital_panel.dta
      Data/Processed/wdi_human_capital_panel.csv
      Output/Logs/02_import_clean_wdi.log

  STATA version:
      15.1 SE
********************************************************************/


/********************************************************************
  1. Load project setup
********************************************************************/

clear all
set more off
version 15.1

do "C:/Users/craig/OneDrive/Desktop/WorldBank_Human_Capital_Stata/Scripts/01_setup.do"


/********************************************************************
  2. Start log file
********************************************************************/

capture log close
log using "$logs/02_import_clean_wdi.log", replace text

display as text "------------------------------------------------------------"
display as text "Starting 02_import_clean_wdi.do"
display as text "------------------------------------------------------------"


/********************************************************************
  3. Import raw WDI wide data safely
********************************************************************/

* We import without using the first row as variable names.
* This avoids problems where STATA names year columns differently.
* The first row will contain the original column names, so we drop it later.

import delimited "$raw/WB_WDI_WIDEF.csv", clear varnames(nonames) stringcols(_all)

display as text "Raw WDI data imported successfully using generic variable names."

describe
count


/********************************************************************
  4. Rename important metadata columns
********************************************************************/

* Column positions in the raw file:
* v5  = REF_AREA
* v6  = INDICATOR
* v7  = SEX
* v10 = UNIT_MEASURE
* v23 = REF_AREA_LABEL
* v24 = INDICATOR_LABEL
* v25 = SEX_LABEL
* v28 = UNIT_MEASURE_LABEL

rename v5  ref_area
rename v6  indicator
rename v7  sex
rename v10 unit_measure

rename v23 ref_area_label
rename v24 indicator_label
rename v25 sex_label
rename v28 unit_measure_label


/********************************************************************
  5. Rename year columns
********************************************************************/

* Year columns are in positions v40 to v105.
* v40 = 1960
* v41 = 1961
* ...
* v105 = 2025

local col = 40

forvalues yr = 1960/2025 {
    rename v`col' y`yr'
    local col = `col' + 1
}

display as text "Year columns renamed as y1960-y2025."


/********************************************************************
  6. Drop first row containing original CSV headers
********************************************************************/

drop in 1

display as text "Original header row dropped."

count


/********************************************************************
  7. Keep only the indicators required for this project
********************************************************************/

gen keep_indicator = 0

* Response variable components: survival to age 65
replace keep_indicator = 1 if indicator == "WB_WDI_SP_DYN_TO65_FE_ZS"
replace keep_indicator = 1 if indicator == "WB_WDI_SP_DYN_TO65_MA_ZS"

* GDP per capita
replace keep_indicator = 1 if indicator == "WB_WDI_NY_GDP_PCAP_CD"
replace keep_indicator = 1 if indicator == "WB_WDI_NY_GDP_PCAP_PP_KD"

* Current health expenditure per capita
replace keep_indicator = 1 if indicator == "WB_WDI_SH_XPD_CHEX_PC_CD"
replace keep_indicator = 1 if indicator == "WB_WDI_SH_XPD_CHEX_PP_CD"

* Government expenditure on education
replace keep_indicator = 1 if indicator == "WB_WDI_SE_XPD_TOTL_GD_ZS"
replace keep_indicator = 1 if indicator == "WB_WDI_SE_XPD_TOTL_GB_ZS"

* Access to electricity
replace keep_indicator = 1 if indicator == "WB_WDI_EG_ELC_ACCS_ZS"

* Urban population share
replace keep_indicator = 1 if indicator == "WB_WDI_SP_URB_TOTL_IN_ZS"

* Fertility rate
replace keep_indicator = 1 if indicator == "WB_WDI_SP_DYN_TFRT_IN"

* Internet use
replace keep_indicator = 1 if indicator == "WB_WDI_IT_NET_USER_ZS"

* Unemployment rate
replace keep_indicator = 1 if indicator == "WB_WDI_SL_UEM_TOTL_ZS"

* Secondary school enrollment
replace keep_indicator = 1 if indicator == "WB_WDI_SE_SEC_ENRR"
replace keep_indicator = 1 if indicator == "WB_WDI_SE_SEC_NENR"

keep if keep_indicator == 1
drop keep_indicator

display as text "Selected indicators retained."
tab indicator


/********************************************************************
  8. Keep useful metadata and year variables
********************************************************************/

keep ref_area ref_area_label indicator indicator_label sex sex_label ///
     unit_measure unit_measure_label y1960-y2025

rename ref_area       countrycode
rename ref_area_label countryname

display as text "Relevant metadata and year variables retained."


/********************************************************************
  9. Reshape from wide year format to long country-year format
********************************************************************/

reshape long y, i(countrycode countryname indicator sex unit_measure) j(year)

rename y value

* Convert value to numeric.
destring value, replace ignore("NA") force

display as text "Data reshaped from wide to long format."

describe
summarize year value


/********************************************************************
  10. Create short indicator names
********************************************************************/

gen indicator_short = ""

replace indicator_short = "surv65_f"        if indicator == "WB_WDI_SP_DYN_TO65_FE_ZS"
replace indicator_short = "surv65_m"        if indicator == "WB_WDI_SP_DYN_TO65_MA_ZS"

replace indicator_short = "gdppc"           if indicator == "WB_WDI_NY_GDP_PCAP_CD"
replace indicator_short = "gdppc_ppp_k"     if indicator == "WB_WDI_NY_GDP_PCAP_PP_KD"

replace indicator_short = "healthexppc"     if indicator == "WB_WDI_SH_XPD_CHEX_PC_CD"
replace indicator_short = "healthexppc_ppp" if indicator == "WB_WDI_SH_XPD_CHEX_PP_CD"

replace indicator_short = "educ_gdp"        if indicator == "WB_WDI_SE_XPD_TOTL_GD_ZS"
replace indicator_short = "educ_govexp"     if indicator == "WB_WDI_SE_XPD_TOTL_GB_ZS"

replace indicator_short = "electricity"     if indicator == "WB_WDI_EG_ELC_ACCS_ZS"
replace indicator_short = "urban_share"     if indicator == "WB_WDI_SP_URB_TOTL_IN_ZS"
replace indicator_short = "fertility"       if indicator == "WB_WDI_SP_DYN_TFRT_IN"
replace indicator_short = "internet"        if indicator == "WB_WDI_IT_NET_USER_ZS"
replace indicator_short = "unemployment"    if indicator == "WB_WDI_SL_UEM_TOTL_ZS"

replace indicator_short = "sec_enroll_g"    if indicator == "WB_WDI_SE_SEC_ENRR"
replace indicator_short = "sec_enroll_n"    if indicator == "WB_WDI_SE_SEC_NENR"

drop if indicator_short == ""

display as text "Short indicator names created."
tab indicator_short


/********************************************************************
  11. Keep only necessary variables before reshaping to analysis format
********************************************************************/

keep countrycode countryname year indicator_short value

duplicates report countrycode year indicator_short

collapse (mean) value, by(countrycode countryname year indicator_short)

display as text "Dataset collapsed to unique country-year-indicator level."


/********************************************************************
  12. Reshape to country-year panel format
********************************************************************/

reshape wide value, i(countrycode countryname year) j(indicator_short) string

rename value* *

display as text "Dataset reshaped to country-year panel format."

describe


/********************************************************************
  13. Create response variable: survival to age 65
********************************************************************/

egen surv65 = rowmean(surv65_f surv65_m)

label variable surv65   "Survival to age 65, average of female and male (% of cohort)"
label variable surv65_f "Survival to age 65, female (% of cohort)"
label variable surv65_m "Survival to age 65, male (% of cohort)"


/********************************************************************
  14. Create log-transformed variables
********************************************************************/

gen log_gdppc = .
replace log_gdppc = log(gdppc) if gdppc > 0

gen log_gdppc_ppp_k = .
replace log_gdppc_ppp_k = log(gdppc_ppp_k) if gdppc_ppp_k > 0

gen log_healthexppc = .
replace log_healthexppc = log(healthexppc) if healthexppc > 0

gen log_healthexppc_ppp = .
replace log_healthexppc_ppp = log(healthexppc_ppp) if healthexppc_ppp > 0

label variable log_gdppc           "Log GDP per capita, current US$"
label variable log_gdppc_ppp_k     "Log GDP per capita, PPP constant 2021 international $"
label variable log_healthexppc     "Log current health expenditure per capita, current US$"
label variable log_healthexppc_ppp "Log current health expenditure per capita, PPP current international $"


/********************************************************************
  15. Label main explanatory variables
********************************************************************/

label variable gdppc           "GDP per capita, current US$"
label variable gdppc_ppp_k     "GDP per capita, PPP constant 2021 international $"

label variable healthexppc     "Current health expenditure per capita, current US$"
label variable healthexppc_ppp "Current health expenditure per capita, PPP current international $"

label variable educ_gdp        "Government expenditure on education, total (% of GDP)"
label variable educ_govexp     "Government expenditure on education, total (% of government expenditure)"

label variable electricity     "Access to electricity (% of population)"
label variable urban_share     "Urban population (% of total population)"
label variable fertility       "Fertility rate, total (births per woman)"
label variable internet        "Individuals using the Internet (% of population)"
label variable unemployment    "Unemployment, total (% of total labor force), modeled ILO estimate"

label variable sec_enroll_g    "School enrollment, secondary (% gross)"
label variable sec_enroll_n    "School enrollment, secondary (% net)"


/********************************************************************
  16. Restrict to preferred analysis years
********************************************************************/

keep if inrange(year, 2000, 2023)

display as text "Dataset restricted to years 2000 to 2023."

tab year


/********************************************************************
  17. Remove observations with missing response variable
********************************************************************/

display as text "Observations before dropping missing surv65:"
count

drop if missing(surv65)

display as text "Observations after dropping missing surv65:"
count


/********************************************************************
  18. Create sample completeness indicators
********************************************************************/

egen n_predictors_available = rownonmiss( ///
    gdppc ///
    gdppc_ppp_k ///
    healthexppc ///
    healthexppc_ppp ///
    educ_gdp ///
    educ_govexp ///
    electricity ///
    urban_share ///
    fertility ///
    internet ///
    unemployment ///
    sec_enroll_g ///
    sec_enroll_n ///
    log_gdppc ///
    log_gdppc_ppp_k ///
    log_healthexppc ///
    log_healthexppc_ppp)

label variable n_predictors_available "Number of available predictor variables"

gen complete_main = !missing( ///
    surv65, ///
    gdppc, ///
    healthexppc, ///
    educ_gdp, ///
    electricity, ///
    urban_share, ///
    fertility, ///
    internet, ///
    unemployment, ///
    sec_enroll_g, ///
    log_gdppc, ///
    log_healthexppc)

label variable complete_main "Complete case for main prediction variables"

tab complete_main


/********************************************************************
  19. Declare panel structure
********************************************************************/

encode countrycode, gen(country_id)

label variable country_id "Numeric country identifier"

xtset country_id year


/********************************************************************
  20. Order variables
********************************************************************/

order countrycode countryname country_id year ///
      surv65 surv65_f surv65_m ///
      gdppc log_gdppc gdppc_ppp_k log_gdppc_ppp_k ///
      healthexppc log_healthexppc healthexppc_ppp log_healthexppc_ppp ///
      educ_gdp educ_govexp ///
      electricity urban_share fertility internet unemployment ///
      sec_enroll_g sec_enroll_n ///
      n_predictors_available complete_main


/********************************************************************
  21. Basic checks
********************************************************************/

display as text "Summary of key variables:"

summarize surv65 gdppc healthexppc educ_gdp electricity urban_share ///
          fertility internet unemployment sec_enroll_g log_gdppc log_healthexppc

display as text "Missingness in main variables:"

misstable summarize surv65 gdppc healthexppc educ_gdp electricity urban_share ///
                   fertility internet unemployment sec_enroll_g ///
                   log_gdppc log_healthexppc


/********************************************************************
  22. Save cleaned dataset
********************************************************************/

compress

save "$processed/wdi_human_capital_panel.dta", replace

export delimited using "$processed/wdi_human_capital_panel.csv", replace

display as result "Cleaned WDI panel dataset saved successfully:"
display as result "$processed/wdi_human_capital_panel.dta"
display as result "$processed/wdi_human_capital_panel.csv"


/********************************************************************
  23. Close log
********************************************************************/

display as text "------------------------------------------------------------"
display as result "02_import_clean_wdi.do completed successfully"
display as text "------------------------------------------------------------"

log close
