*===============================================================================*
* PURPOSE
* File: 10_raw_codes_by_year_haryana_1974_97.do
*
* The raw district codes of Haryana in each ASI year, with no matching at all.
* Sheet "Codes": one column per year, listing the codes used that year in
* ascending order from the top (a year with 12 codes fills 12 rows). Rows do
* not stand for anything; row 5 in two years need not be the same code.
* Sheet "Factories": one row per code value, one column per year, the number
* of factories (returns) under that code that year. Every code value is kept
* as it is, including stray values with 1-12 factories; returns with no code
* are the last row.
* Unit: district code x round.
* Years: rounds 1974-75, 1976-77, 1977-78, 1979-80 to 1997-98.
* Inputs:
*   $data/asi_haryana_returns_1974_86.dta (01): rounds 1974-1986
*   $data/asi_haryana_raw_1984_94.dta (01b): rounds 1987-1994
*   $data/asi_haryana_1993_97.dta (01c): rounds 1995-1997
* Key steps:
*   1. Stack the three files, one source per round (the same split as 06, 08).
*   2. Count returns by round and raw code.
*   3. Excel (two sheets) and the same two tables in one PDF.
* Timing/identifiers:
*   Counts are returns, unweighted (weights are missing in 1987-88 and
*   1988-89). Team file rounds use the default sample (dflt == 1).
* Saves:
*   $tab/raw_codes_by_year_haryana_1974_97.xlsx
*   $tab/raw_codes_by_year_haryana_1974_97.pdf
*   $logs/10_raw_codes_by_year_haryana_1974_97.log
*===============================================================================*

*-------------------------------------------------------------------------------
* Setup: years shown as columns.
*-------------------------------------------------------------------------------
#d ;
global raw_code_rounds "1974 1976 1977 1979 1980 1981 1982 1983 1984 1985
    1986 1987 1988 1989 1990 1991 1992 1993 1994 1995 1996 1997";
#d cr

log using "$logs/10_raw_codes_by_year_haryana_1974_97.log", replace text name(rawcodes)

*-------------------------------------------------------------------------------
* 1. One row per return: round and district code as written in the data.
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
* 2. Count returns by round and raw code. No code -> 999, so it sorts last.
*-------------------------------------------------------------------------------
generate int code_row = cond(missing(dist), 999, dist)
contract round code_row, freq(plants)
isid round code_row
* Same total as step 08 (which groups stray codes); a check that no return is
* lost.
quietly summarize plants
display "Returns counted: " r(sum)
generate str7 code_cell = string(code_row)
tempfile counts_long
save `counts_long'

*-------------------------------------------------------------------------------
* 3a. Excel. Sheet "Codes": each year's codes listed from the top, ascending.
*-------------------------------------------------------------------------------
* Returns with no code are left out of this sheet (they have no code to show);
* they are the last row of the "Factories" sheet. position = the code's place
* in that year's ascending list; it only sets the row.
keep round code_row code_cell
drop if code_row == 999
bysort round (code_row): generate int position = _n
drop code_row
reshape wide code_cell, i(position) j(round)
sort position
drop position
order code_cell*
foreach y of global raw_code_rounds {
    label variable code_cell`y' "`y'"
}
tempfile t_codes
save `t_codes'
#d ;
export excel using "$tab/raw_codes_by_year_haryana_1974_97.xlsx",
    sheet("Codes") firstrow(varlabels) replace;
#d cr

* Sheet "Factories": same layout, number of factories under the code.
use `counts_long', clear
keep round code_row plants
reshape wide plants, i(code_row) j(round)
generate str7 code = cond(code_row == 999, "No code", string(code_row))
order code
sort code_row
drop code_row
label variable code "Code"
foreach y of global raw_code_rounds {
    label variable plants`y' "`y'"
}
tempfile t_plants
save `t_plants'
#d ;
export excel using "$tab/raw_codes_by_year_haryana_1974_97.xlsx",
    sheet("Factories") firstrow(varlabels) sheetreplace;
#d cr

* Bold header rows ("Codes": 22 year columns; "Factories": code + 22 years)
* and the code column of "Factories" (the data in memory).
local last_row = _N + 1
putexcel set "$tab/raw_codes_by_year_haryana_1974_97.xlsx", modify sheet("Codes")
putexcel A1:V1, bold
putexcel set "$tab/raw_codes_by_year_haryana_1974_97.xlsx", modify sheet("Factories")
putexcel A1:W1, bold
putexcel A1:A`last_row', bold
putexcel clear

*-------------------------------------------------------------------------------
* 3b. PDF: the two tables, landscape, one per page. (Bolding a whole column
*     on top of the header row makes putpdf fail with "failed to add table",
*     so only header rows are bold.)
*-------------------------------------------------------------------------------
putpdf clear
putpdf begin, pagesize(A4) landscape font("Helvetica", 8) margin(all, 0.3in)

* Page 1: codes used in each year.
putpdf paragraph
putpdf text ("Haryana: ASI district codes used in each year, as written in the data"), bold font("Helvetica", 12)
use `t_codes', clear
local cells ""
foreach y of global raw_code_rounds {
    local cells "`cells' code_cell`y'"
}
putpdf table tc = data(`cells'), varnames border(all, single, gray) halign(center)
putpdf table tc(., .), font("Helvetica", 7)
local col = 1
foreach y of global raw_code_rounds {
    putpdf table tc(1, `col') = ("`y'"), bold font("Helvetica", 7)
    local col = `col' + 1
}

* Page 2: factories under each code.
putpdf pagebreak
putpdf paragraph
putpdf text ("Haryana: number of factories under each ASI district code, by year (blank = code not used)"), bold font("Helvetica", 12)
* No footnote under this table: the table fills the page, and a paragraph
* after it would start a page of its own.
use `t_plants', clear
* Counts as text, so an unused code shows as a blank cell, not ".".
local cells ""
foreach y of global raw_code_rounds {
    tostring plants`y', replace
    replace plants`y' = "" if plants`y' == "."
    local cells "`cells' plants`y'"
}
putpdf table tp = data(code `cells'), varnames border(all, single, gray) halign(center)
putpdf table tp(., .), font("Helvetica", 6)
putpdf table tp(1, 1) = ("Code"), bold font("Helvetica", 6)
local col = 2
foreach y of global raw_code_rounds {
    putpdf table tp(1, `col') = ("`y'"), bold font("Helvetica", 6)
    local col = `col' + 1
}

putpdf save "$tab/raw_codes_by_year_haryana_1974_97.pdf", replace

log close rawcodes
