*===============================================================================*
* PURPOSE
* File: 11_weighted_factories_haryana_1974_86.do
*
* Haryana: weighted number of factories under each ASI district code in each
* survey year, from the team's cleaned ASI data only, with a total row. Used
* to see when the district codes change meaning (a code's count jumps while
* the state total does not).
* Unit: ASI district code (row) x survey year (column), Haryana.
* Years: rounds 1974-75, 1976-77, 1977-78, 1979-80 to 1986-87 (the years in
*   asi_clean.dta; 1987-88 to 1990-91 are added once they are cleaned).
* Inputs:
*   $raw_asi_clean/asi_clean.dta (one row per return; made by KLS_11_clean.do)
* Key steps:
*   1. Keep Haryana (state code 14). Codes with fewer than 5 returns in a year
*      -> district missing (data entry errors), shown in the row "No code".
*   2. One collapse with the sampling weight as pweight.
*   3. Excel: codes as rows, years as columns, a total row. No colours.
* Timing/identifiers:
*   "year" is the first calendar year of the round (1986 = 1986-87).
*   weight is the ASI multiplier: 1 for census-sector factories (surveyed
*   every year), 2 for sample-sector factories (a 50% sample each year), per
*   the IHSN ASI Summary reports 1974-75 to 1986-87.
* Saves:
*   $tab/factories_by_code_haryana_1974_86.xlsx
*   $logs/11_weighted_factories_haryana_1974_86.log
*===============================================================================*

log using "$logs/11_weighted_factories_haryana_1974_86.log", replace text name(weighted)

*-------------------------------------------------------------------------------
* 1. Haryana returns. Codes with fewer than 5 returns in a year are set to
*    missing ("No code"): 29 of 16,791 returns.
*-------------------------------------------------------------------------------
use year st_code dist_code weight using "$raw_asi_clean/asi_clean.dta", clear
keep if st_code == "14"
assert inlist(weight, 1, 2)
assert !missing(dist_code)
bysort year dist_code: generate returns_in_code = _N
replace dist_code = . if returns_in_code < 5

*-------------------------------------------------------------------------------
* 2. Weighted number of factories by code and year. factory = 1 for every
*    return, so its (sum) with [pweight = weight] is the sum of the weights.
*    "No code" is stored as 99 so it sorts after the real codes.
*-------------------------------------------------------------------------------
generate byte factory = 1
collapse (sum) factories = factory [pweight = weight], by(dist_code year)
replace dist_code = 99 if missing(dist_code)
isid dist_code year

* Total row: all codes added up, including "No code" (stored as 100, last).
preserve
    collapse (sum) factories, by(year)
    generate dist_code = 100
    tempfile state_total
    save `state_total'
restore
append using `state_total'
isid dist_code year

*-------------------------------------------------------------------------------
* 3. Excel: one row per code, one column per year (blank = code not used).
*-------------------------------------------------------------------------------
reshape wide factories, i(dist_code) j(year)
sort dist_code
generate str7 code = cond(dist_code == 99, "No code", cond(dist_code == 100, "Total", string(dist_code)))
order code
drop dist_code
label variable code "District code"
* Columns named by round, e.g. factories1986 -> "1986-87".
foreach v of varlist factories* {
    local y = substr("`v'", 10, 4)
    label variable `v' "`y'-`=substr(string(`y' + 1), 3, 2)'"
}
list, noobs clean
#d ;
export excel using "$tab/factories_by_code_haryana_1974_86.xlsx",
    sheet("Haryana") firstrow(varlabels) replace;
#d cr

log close weighted
