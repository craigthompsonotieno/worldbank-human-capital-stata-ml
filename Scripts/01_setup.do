/********************************************************************
  Project: World Bank Human Capital / WDI Machine Learning Project
  File:    01_setup.do
  Purpose: Define project folders, create missing folders, and set
           general STATA options.

  Notes:
  - This script does not import or clean data.
  - It only prepares the working environment.
  - Other scripts can call this setup file at the beginning.
********************************************************************/


/********************************************************************
  1. Basic STATA settings
********************************************************************/

version 15.1
set more off

* Do not clear data here.
* This setup file may be called from other scripts after data is loaded.
* If we include "clear all" here, it may accidentally remove data from memory.


/********************************************************************
  2. Define main project folder
********************************************************************/

* Main project folder
global project "C:/Users/craig/OneDrive/Desktop/WorldBank_Human_Capital_Stata"

* Confirm project path
display as text "Project folder is:"
display as result "$project"


/********************************************************************
  3. Define subfolders
********************************************************************/

* Data folders
global data      "$project/Data"
global raw       "$project/Data/Raw"
global processed "$project/Data/Processed"

* Output folders
global output "$project/Output"
global graphs "$project/Output/Graphs"
global logs   "$project/Output/Logs"
global models "$project/Output/Models"
global tables "$project/Output/Tables"

* Scripts folder
global scripts "$project/Scripts"


/********************************************************************
  4. Create folders if they do not already exist
********************************************************************/

* Main folders
capture mkdir "$data"
capture mkdir "$output"
capture mkdir "$scripts"

* Data subfolders
capture mkdir "$raw"
capture mkdir "$processed"

* Output subfolders
capture mkdir "$graphs"
capture mkdir "$logs"
capture mkdir "$models"
capture mkdir "$tables"


/********************************************************************
  5. Set working directory
********************************************************************/

cd "$project"

display as text "Current working directory is:"
pwd


/********************************************************************
  6. Check whether raw data files exist
********************************************************************/

* WDI data file
capture confirm file "$raw/WB_WDI_WIDEF.csv"

if _rc == 0 {
    display as result "Found raw WDI data file: WB_WDI_WIDEF.csv"
}
else {
    display as error "WARNING: WB_WDI_WIDEF.csv not found in Data/Raw"
    display as error "Expected location: $raw/WB_WDI_WIDEF.csv"
}

* WDI data dictionary
capture confirm file "$raw/WB_WDI_DATADICT.csv"

if _rc == 0 {
    display as result "Found data dictionary file: WB_WDI_DATADICT.csv"
}
else {
    display as error "WARNING: WB_WDI_DATADICT.csv not found in Data/Raw"
    display as error "Expected location: $raw/WB_WDI_DATADICT.csv"
}


/********************************************************************
  7. Display folder globals for confirmation
********************************************************************/

display as text "------------------------------------------------------------"
display as text "Project paths loaded successfully"
display as text "------------------------------------------------------------"

display as text "Raw data folder:        " as result "$raw"
display as text "Processed data folder:  " as result "$processed"
display as text "Graphs folder:          " as result "$graphs"
display as text "Logs folder:            " as result "$logs"
display as text "Models folder:          " as result "$models"
display as text "Tables folder:          " as result "$tables"
display as text "Scripts folder:         " as result "$scripts"

display as text "------------------------------------------------------------"
display as result "01_setup.do completed successfully"
display as text "------------------------------------------------------------"
