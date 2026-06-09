clear all
set more off
version 15.1

* Project: World Bank Human Capital / WDI Machine Learning Project
* File: 04_clustering.do
* Purpose: Cluster countries/country-years using selected WDI indicators
* Input: Data/Processed/wdi_human_capital_eda.dta
* Outputs: Clustered dataset, cluster summary tables, graphs, and log file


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
log using "$logs/04_clustering.log", replace text

display as text "------------------------------------------------------------"
display as text "Starting 04_clustering.do"
display as text "------------------------------------------------------------"

display as text "Log file location:"
display as result "$logs/04_clustering.log"


*------------------------------------------------------------
* 4. Load EDA dataset
*------------------------------------------------------------

use "$processed/wdi_human_capital_eda.dta", clear

display as text "EDA dataset loaded successfully."

describe
count


*------------------------------------------------------------
* 5. Define clustering variables
*------------------------------------------------------------

global cluster_vars ///
    surv65 ///
    log_gdppc ///
    log_healthexppc ///
    educ_gdp ///
    electricity ///
    urban_share ///
    fertility ///
    internet ///
    unemployment ///
    sec_enroll_g

display as text "Variables selected for clustering:"
display as result "$cluster_vars"


*------------------------------------------------------------
* 6. Check availability of clustering variables
*------------------------------------------------------------

display as text "Missingness in clustering variables:"
misstable summarize $cluster_vars

display as text "Summary of clustering variables:"
summarize $cluster_vars


*------------------------------------------------------------
* 7. Keep clustering sample
*------------------------------------------------------------

egen n_cluster_vars_available = rownonmiss($cluster_vars)

gen cluster_sample = n_cluster_vars_available == 10

label variable n_cluster_vars_available "Number of available clustering variables"
label variable cluster_sample "Complete case for clustering variables"

display as text "Clustering sample indicator:"
tab cluster_sample

display as text "Observations before keeping complete clustering sample:"
count

keep if cluster_sample == 1

display as text "Observations after keeping complete clustering sample:"
count

display as text "Countries in clustering sample:"
egen tag_cluster_country = tag(countrycode)
count if tag_cluster_country == 1
drop tag_cluster_country


*------------------------------------------------------------
* 8. Stop if clustering sample is empty
*------------------------------------------------------------

quietly count

if r(N) == 0 {
    display as error "ERROR: No complete observations available for clustering."
    display as error "Consider reducing the number of clustering variables."
    log close
    exit 2000
}


*------------------------------------------------------------
* 9. Standardize clustering variables
*------------------------------------------------------------

foreach var of global cluster_vars {

    capture drop z_`var'
    egen z_`var' = std(`var')

    label variable z_`var' "Standardized `var'"
}

global z_cluster_vars ///
    z_surv65 ///
    z_log_gdppc ///
    z_log_healthexppc ///
    z_educ_gdp ///
    z_electricity ///
    z_urban_share ///
    z_fertility ///
    z_internet ///
    z_unemployment ///
    z_sec_enroll_g

display as text "Standardized clustering variables created."

summarize $z_cluster_vars


*------------------------------------------------------------
* 10. Run k-means clustering: 3, 4, and 5 cluster solutions
*------------------------------------------------------------

set seed 12345

capture drop cluster_k3
capture drop cluster_k4
capture drop cluster_k5

cluster drop _all

cluster kmeans $z_cluster_vars, k(3) name(km3) start(random) measure(L2) generate(cluster_k3)

cluster kmeans $z_cluster_vars, k(4) name(km4) start(random) measure(L2) generate(cluster_k4)

cluster kmeans $z_cluster_vars, k(5) name(km5) start(random) measure(L2) generate(cluster_k5)

label variable cluster_k3 "K-means cluster assignment, k=3"
label variable cluster_k4 "K-means cluster assignment, k=4"
label variable cluster_k5 "K-means cluster assignment, k=5"

display as text "K-means clustering completed."

display as text "Cluster distribution, k=3:"
tab cluster_k3

display as text "Cluster distribution, k=4:"
tab cluster_k4

display as text "Cluster distribution, k=5:"
tab cluster_k5


*------------------------------------------------------------
* 11. Save cluster summary table: k=3
*------------------------------------------------------------

preserve

    collapse ///
        (count) n_obs = surv65 ///
        (mean) surv65 log_gdppc log_healthexppc educ_gdp electricity ///
               urban_share fertility internet unemployment sec_enroll_g, ///
        by(cluster_k3)

    sort cluster_k3

    export delimited using "$tables/cluster_summary_k3.csv", replace

restore

display as result "Saved:"
display as result "$tables/cluster_summary_k3.csv"


*------------------------------------------------------------
* 12. Save cluster summary table: k=4
*------------------------------------------------------------

preserve

    collapse ///
        (count) n_obs = surv65 ///
        (mean) surv65 log_gdppc log_healthexppc educ_gdp electricity ///
               urban_share fertility internet unemployment sec_enroll_g, ///
        by(cluster_k4)

    sort cluster_k4

    export delimited using "$tables/cluster_summary_k4.csv", replace

restore

display as result "Saved:"
display as result "$tables/cluster_summary_k4.csv"


*------------------------------------------------------------
* 13. Save cluster summary table: k=5
*------------------------------------------------------------

preserve

    collapse ///
        (count) n_obs = surv65 ///
        (mean) surv65 log_gdppc log_healthexppc educ_gdp electricity ///
               urban_share fertility internet unemployment sec_enroll_g, ///
        by(cluster_k5)

    sort cluster_k5

    export delimited using "$tables/cluster_summary_k5.csv", replace

restore

display as result "Saved:"
display as result "$tables/cluster_summary_k5.csv"


*------------------------------------------------------------
* 14. Create country-level latest cluster assignment
*------------------------------------------------------------

preserve

    bysort countrycode: egen latest_year = max(year)

    keep if year == latest_year

    keep countrycode countryname year cluster_k3 cluster_k4 cluster_k5 ///
         surv65 log_gdppc log_healthexppc educ_gdp electricity urban_share ///
         fertility internet unemployment sec_enroll_g

    sort countryname

    export delimited using "$tables/country_latest_clusters.csv", replace

restore

display as result "Saved:"
display as result "$tables/country_latest_clusters.csv"


*------------------------------------------------------------
* 15. Graph cluster size: k=3
*------------------------------------------------------------

graph bar (count), ///
    over(cluster_k3) ///
    title("Cluster size, k = 3") ///
    ytitle("Number of country-year observations")

graph export "$graphs/18_cluster_size_k3.png", replace width(2000)

display as result "Graph saved:"
display as result "$graphs/18_cluster_size_k3.png"


*------------------------------------------------------------
* 16. Graph cluster size: k=4
*------------------------------------------------------------

graph bar (count), ///
    over(cluster_k4) ///
    title("Cluster size, k = 4") ///
    ytitle("Number of country-year observations")

graph export "$graphs/19_cluster_size_k4.png", replace width(2000)

display as result "Graph saved:"
display as result "$graphs/19_cluster_size_k4.png"


*------------------------------------------------------------
* 17. Graph cluster size: k=5
*------------------------------------------------------------

graph bar (count), ///
    over(cluster_k5) ///
    title("Cluster size, k = 5") ///
    ytitle("Number of country-year observations")

graph export "$graphs/20_cluster_size_k5.png", replace width(2000)

display as result "Graph saved:"
display as result "$graphs/20_cluster_size_k5.png"


*------------------------------------------------------------
* 18. Scatter plot of clusters: survival and log GDP per capita
*------------------------------------------------------------

twoway ///
    (scatter surv65 log_gdppc if cluster_k3 == 1) ///
    (scatter surv65 log_gdppc if cluster_k3 == 2) ///
    (scatter surv65 log_gdppc if cluster_k3 == 3), ///
    title("Clusters by survival and log GDP per capita, k = 3") ///
    xtitle("Log GDP per capita") ///
    ytitle("Survival to age 65 (%)") ///
    legend(order(1 "Cluster 1" 2 "Cluster 2" 3 "Cluster 3"))

graph export "$graphs/21_clusters_k3_surv65_log_gdppc.png", replace width(2000)

display as result "Graph saved:"
display as result "$graphs/21_clusters_k3_surv65_log_gdppc.png"


*------------------------------------------------------------
* 19. Scatter plot of clusters: survival and health expenditure
*------------------------------------------------------------

twoway ///
    (scatter surv65 log_healthexppc if cluster_k3 == 1) ///
    (scatter surv65 log_healthexppc if cluster_k3 == 2) ///
    (scatter surv65 log_healthexppc if cluster_k3 == 3), ///
    title("Clusters by survival and health expenditure, k = 3") ///
    xtitle("Log health expenditure per capita") ///
    ytitle("Survival to age 65 (%)") ///
    legend(order(1 "Cluster 1" 2 "Cluster 2" 3 "Cluster 3"))

graph export "$graphs/22_clusters_k3_surv65_log_health.png", replace width(2000)

display as result "Graph saved:"
display as result "$graphs/22_clusters_k3_surv65_log_health.png"


*------------------------------------------------------------
* 20. Interpret cluster profiles for k=3
*------------------------------------------------------------

display as text "------------------------------------------------------------"
display as text "Cluster profile, k = 3"
display as text "------------------------------------------------------------"

tabstat surv65 log_gdppc log_healthexppc educ_gdp electricity urban_share ///
        fertility internet unemployment sec_enroll_g, ///
        by(cluster_k3) statistics(n mean sd min max) columns(statistics)


*------------------------------------------------------------
* 21. Create simple descriptive cluster labels for k=3
*------------------------------------------------------------

capture drop cluster_k3_label

gen cluster_k3_label = ""

replace cluster_k3_label = "Cluster 1" if cluster_k3 == 1
replace cluster_k3_label = "Cluster 2" if cluster_k3 == 2
replace cluster_k3_label = "Cluster 3" if cluster_k3 == 3

label variable cluster_k3_label "Descriptive label for k=3 cluster"


*------------------------------------------------------------
* 22. Save clustered dataset
*------------------------------------------------------------

compress

save "$processed/wdi_human_capital_clustered.dta", replace

export delimited using "$processed/wdi_human_capital_clustered.csv", replace

display as result "Clustered dataset saved:"
display as result "$processed/wdi_human_capital_clustered.dta"
display as result "$processed/wdi_human_capital_clustered.csv"


*------------------------------------------------------------
* 23. Show directory contents for confirmation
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
* 24. Close log
*------------------------------------------------------------

display as text "------------------------------------------------------------"
display as result "04_clustering.do completed successfully"
display as text "------------------------------------------------------------"

log close
