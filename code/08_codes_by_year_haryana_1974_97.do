*===============================================================================*
* PURPOSE
* File: 08_codes_by_year_haryana_1974_97.do
*
* Simple look-up table: for each year, every ASI district code used in
* Haryana and the number of factories (returns) under it. No matching: a row
* is a code number as written in the data, whatever place it stood for that
* year. Codes outside the valid list are grouped in one row, and returns
* without a code in another.
* Unit: district code x round.
* Years: rounds 1974-75, 1976-77, 1977-78, 1979-80 to 1997-98.
* Inputs:
*   $data/asi_haryana_returns_1974_86.dta (01): rounds 1974-1986
*   $data/asi_haryana_raw_1984_94.dta (01b): rounds 1987-1994
*   $data/asi_haryana_1993_97.dta (01c): rounds 1995-1997
* Key steps:
*   1. Stack the three files, one source per round (the same split as 06).
*   2. Count returns by round and code; codes above the valid list (12 to
*      1988-89, 14 in 1989-90 and 1990-91, 16 from 1991-92) go to row 99
*      "other code", returns with no code to row 98 "no code".
*   3. Excel (rows = codes, columns = years) and the same table as a PDF.
* Timing/identifiers:
*   Counts are returns, unweighted (weights are missing in 1987-88 and
*   1988-89). Team file rounds use the default sample (dflt == 1).
* Saves:
*   $data/asi_haryana_codes_by_year_1974_97.dta (used by step 09)
*   $tab/codes_by_year_haryana_1974_97.xlsx
*   $fig/codes_by_year_haryana_1974_97.pdf
*   $fig/codes_by_year_haryana_1974_97.png (for the step 09 PDF)
*   $logs/08_codes_by_year_haryana_1974_97.log
*===============================================================================*

*-------------------------------------------------------------------------------
* Setup: years shown as columns.
*-------------------------------------------------------------------------------
#d ;
global table_rounds "1974 1976 1977 1979 1980 1981 1982 1983 1984 1985 1986
    1987 1988 1989 1990 1991 1992 1993 1994 1995 1996 1997";
#d cr

log using "$logs/08_codes_by_year_haryana_1974_97.log", replace text name(bycode)

*-------------------------------------------------------------------------------
* 1. One row per return: round and district code, from one file per round.
*-------------------------------------------------------------------------------
use year dist dflt using "$data/asi_haryana_returns_1974_86.dta", clear
keep if dflt == 1
rename year round
keep round dist
tempfile part_team
save `part_team'

use round_start distcode using "$data/asi_haryana_raw_1984_94.dta" if inrange(round_start, 1987, 1994), clear
rename (round_start distcode) (round dist)
tempfile part_raw
save `part_raw'

use year dist using "$data/asi_haryana_1993_97.dta" if inrange(year, 1995, 1997), clear
rename year round
append using `part_team' `part_raw'

*-------------------------------------------------------------------------------
* 2. Count returns by round and code. Codes above the valid list for that
*    round go to 99 ("other code"); returns with no code go to 98 ("no code").
*-------------------------------------------------------------------------------
generate byte max_code = cond(round <= 1988, 12, cond(round <= 1990, 14, 16))
generate int code_row = dist
replace code_row = 99 if !missing(dist) & !inrange(dist, 1, max_code)
replace code_row = 98 if missing(dist)
contract round code_row, freq(plants)
isid round code_row
tabulate code_row round [fweight = plants]

*-------------------------------------------------------------------------------
* 3a. Excel: one row per code, one column per year (blank = code not used).
*-------------------------------------------------------------------------------
label variable code_row "ASI district code (98 = no code, 99 = other code)"
label variable plants   "Factories (returns) under the code"
isid round code_row
sort round code_row
cf * using "$data/asi_haryana_codes_by_year_1974_97.dta"
save "$data/asi_haryana_codes_by_year_1974_97.dta", replace
tempfile counts_long
save `counts_long'
reshape wide plants, i(code_row) j(round)
label define code_row_lab 98 "no code" 99 "other code"
label values code_row code_row_lab
label variable code_row "ASI district code"
foreach y of global table_rounds {
    label variable plants`y' "`y'"
}
sort code_row
#d ;
export excel using "$tab/codes_by_year_haryana_1974_97.xlsx",
    sheet("codes_by_year") firstrow(varlabels) replace;
#d cr

*-------------------------------------------------------------------------------
* 3b. Chart: the same table as a plain picture, numbers only. Each cell is the
*     number of factories under that code in that year; blank = code not used.
*     Red lines mark the years the code list changes (1985 and 1991).
*-------------------------------------------------------------------------------
use `counts_long', clear
* Rows from the top: codes 1-16, then "other code", then "no code".
generate row = cond(code_row <= 16, 19 - code_row, cond(code_row == 99, 2, 1))
forvalues c = 1/16 {
    label define row_lab `=19 - `c'' "Code `c'", add
}
label define row_lab 2 "Other code" 1 "No code", add
label values row row_lab
generate str5 plants_label = string(plants)

* Columns evenly spaced, one per survey year (no gap for the missing 1975 and
* 1978 rounds), so three-digit numbers do not run into each other.
egen col = group(round)
forvalues k = 1/`: word count $table_rounds' {
    label define col_lab `k' "`: word `k' of $table_rounds'", add
}
label values col col_lab
quietly summarize col if round == 1985, meanonly
local line_1985 = r(mean) - 0.5
quietly summarize col if round == 1991, meanonly
local line_1991 = r(mean) - 0.5

#d ;
twoway
    (scatter row col, msymbol(none) mlabel(plants_label) mlabposition(0) mlabcolor(black) mlabsize(vsmall)),
    xline(`line_1985' `line_1991', lpattern(solid) lcolor(cranberry))
    yline(2.5, lcolor(gs10))
    xlabel(1(1)22, valuelabel labsize(vsmall) grid glcolor(gs15))
    ylabel(1(1)18, valuelabel angle(0) labsize(small) grid glcolor(gs15))
    xscale(range(0.5 22.5)) yscale(range(0.5 18.5))
    xtitle("Year of the ASI survey", size(small)) ytitle("")
    title("Haryana: number of factories under each ASI district code, by year", size(medium))
    subtitle("Codes exactly as written in the data. Blank = code not used that year.", size(small) margin(b+2))
    note("Red lines: ASI changes its code list in 1985 and 1991, so a code number can mean a different district before and after."
         "1974: almost all factories are under code 1. 1997: the file has only part of that year. Counts are factories (returns), unweighted.", size(vsmall))
    legend(off)
    graphregion(color(white) margin(l+2 r+4)) plotregion(color(white))
    xsize(14) ysize(8);
#d cr

graph export "$fig/codes_by_year_haryana_1974_97.pdf", replace
* PNG copy, requested so the chart can be placed inside the summary PDF of
* step 09 (putpdf takes images, not PDFs).
graph export "$fig/codes_by_year_haryana_1974_97.png", replace width(2800)

log close bycode
