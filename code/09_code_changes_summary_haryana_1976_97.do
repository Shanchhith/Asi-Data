*===============================================================================*
* PURPOSE
* File: 09_code_changes_summary_haryana_1976_97.do
*
* The exhibit for readers: one Excel workbook and one PDF with the same four
* tables. They show when and how the Haryana ASI district codes change, and
* give the crosswalk to trace each district's code across all years.
* Unit: pair of years (table 1); district x year (table 2); changed code
*   (table 3); code x year (table 4).
* Years: rounds 1974-75 to 1997-98.
* Inputs:
*   $data/asi_haryana_code_sources_1976_97.dta (06): matches between years
*   $data/asi_haryana_code_tracker_1976_97.dta (07): code of each district
*   $data/asi_haryana_codes_by_year_1974_97.dta (08): raw counts by code
*   $fig/codes_by_year_haryana_1974_97.png (08): table 4 as a picture
* Key steps:
*   1. Table 1, code changes by year: codes that keep their number, get a new
*      number, or are new districts (years with no change grouped).
*   2. Table 2, crosswalk: each district's code in every year.
*   3. Table 3, every change: old code, new code, factories followed.
*   4. Table 4, factories under each code in each year (raw, no matching).
*   5. Excel workbook and PDF (putpdf).
* Timing/identifiers:
*   1985-86 is a transition year (factories under both old and new codes):
*   1984 is compared with 1986, and 1985 is left out of the crosswalk.
*   Districts are named by their code from 1991-92 (the last code list).
*   A district not yet created has the code of the district it was part of,
*   written "in 4". Weak matches (06) are shown in table 3 only.
* Saves:
*   $tab/haryana_district_codes_1976_97.xlsx
*   $tab/haryana_district_codes_1976_97.pdf
*   $logs/09_code_changes_summary_haryana_1976_97.log
*===============================================================================*

*-------------------------------------------------------------------------------
* Setup: years shown as columns in the crosswalk (table 2) and raw table (4).
*-------------------------------------------------------------------------------
#d ;
global crosswalk_rounds "1976 1977 1979 1980 1981 1982 1983 1984 1986 1987
    1988 1989 1990 1991 1992 1993 1994 1995 1996 1997";
global raw_table_rounds "1974 1976 1977 1979 1980 1981 1982 1983 1984 1985
    1986 1987 1988 1989 1990 1991 1992 1993 1994 1995 1996 1997";
#d cr

log using "$logs/09_code_changes_summary_haryana_1976_97.log", replace text name(report)

*-------------------------------------------------------------------------------
* 1. Table 1: code changes by year. Consecutive pairs with no change and the
*    same number of codes are grouped into one row (e.g. 1979-1984).
*-------------------------------------------------------------------------------
use round_a round_b code_b relation using "$data/asi_haryana_code_sources_1976_97.dta", clear
generate byte n_same  = relation == "same number"
generate byte n_renum = relation == "renumbered"
generate byte n_new   = relation == "split off"
collapse (count) n_codes = code_b (sum) n_same n_renum n_new, by(round_a round_b)
assert n_codes == n_same + n_renum + n_new
sort round_a
generate byte changed = n_renum > 0 | n_new > 0
generate int block = sum(changed | changed[_n - 1] | n_codes != n_codes[_n - 1])
collapse (min) from = round_a (max) to = round_b (first) n_codes n_same n_renum n_new changed, by(block)
* Grouped no-change rows are written as a span of years ("1979-1984"); a
* change is written as the two years compared ("1984 to 1986").
generate str16 years = cond(changed, string(from) + " to " + string(to), string(from) + "-" + string(to))
#d ;
generate str48 what = cond(n_renum > 0 & n_new > 0, "Codes renumbered + 2 new districts",
    cond(n_renum > 0, "Codes renumbered",
    cond(n_new > 0, "2 new districts", "No change")));
#d cr
keep years n_codes n_same n_renum n_new what
list, noobs clean
tempfile t1
save `t1'

*-------------------------------------------------------------------------------
* 2. Table 2: crosswalk. One row per district, its code in each year. A
*    district not yet created shows the code it was part of ("in 4").
*-------------------------------------------------------------------------------
use unit round code in_parent using "$data/asi_haryana_code_tracker_1976_97.dta" if round != 1985, clear
generate str6 cell = cond(in_parent, "in " + string(code), string(code))
keep unit round cell
reshape wide cell, i(unit) j(round)
generate str4 district = string(unit)
order district
drop unit
tempfile t2
save `t2'

*-------------------------------------------------------------------------------
* 3. Table 3: every code that gets a new number or is a new district.
*-------------------------------------------------------------------------------
use round_a round_b code_b source relation weak link_n links_b using "$data/asi_haryana_code_sources_1976_97.dta", clear
keep if relation != "same number"
generate str16 years = string(round_a) + " to " + string(round_b)
generate str18 change = cond(relation == "split off", "New district", "New number")
generate str24 followed = cond(missing(link_n) | links_b == 0, "-", string(link_n) + " of " + string(links_b))
generate str8 strength = cond(weak, "Weak", "Strong")
sort round_a change code_b
keep years source code_b change followed strength
order years source code_b change followed strength
list, noobs clean sepby(years)
tempfile t3
save `t3'

*-------------------------------------------------------------------------------
* 4. Table 4: factories under each code in each year, raw.
*-------------------------------------------------------------------------------
use "$data/asi_haryana_codes_by_year_1974_97.dta", clear
reshape wide plants, i(code_row) j(round)
generate str10 code = cond(code_row == 98, "No code", cond(code_row == 99, "Other", string(code_row)))
order code
drop code_row
tempfile t4
save `t4'

*-------------------------------------------------------------------------------
* 5a. Excel workbook: one sheet per table, plain headers.
*-------------------------------------------------------------------------------
use `t1', clear
order years n_codes n_same n_renum n_new what
label variable years   "Years"
label variable n_codes "Codes"
label variable n_same  "Same number"
label variable n_renum "New number"
label variable n_new   "New district"
label variable what    "Change"
#d ;
export excel using "$tab/haryana_district_codes_1976_97.xlsx",
    sheet("1 Changes by year") firstrow(varlabels) replace;
#d cr

* Year columns are headed by the year (as a label; Stata names cannot be
* numbers).
use `t2', clear
label variable district "District"
foreach y of global crosswalk_rounds {
    label variable cell`y' "`y'"
}
#d ;
export excel using "$tab/haryana_district_codes_1976_97.xlsx",
    sheet("2 Crosswalk") firstrow(varlabels) sheetreplace;
#d cr

use `t3', clear
label variable years    "Years"
label variable source   "Old code"
label variable code_b   "New code"
label variable change   "Change"
label variable followed "Factories followed"
label variable strength "Strength"
#d ;
export excel using "$tab/haryana_district_codes_1976_97.xlsx",
    sheet("3 All changes") firstrow(varlabels) sheetreplace;
#d cr

use `t4', clear
label variable code "Code"
foreach y of global raw_table_rounds {
    label variable plants`y' "`y'"
}
#d ;
export excel using "$tab/haryana_district_codes_1976_97.xlsx",
    sheet("4 Factories by code") firstrow(varlabels) sheetreplace;
#d cr

* Bold header row and first column.
putexcel set "$tab/haryana_district_codes_1976_97.xlsx", modify sheet("1 Changes by year")
putexcel A1:F1, bold
putexcel set "$tab/haryana_district_codes_1976_97.xlsx", modify sheet("2 Crosswalk")
putexcel A1:U1, bold
putexcel A1:A17, bold
putexcel set "$tab/haryana_district_codes_1976_97.xlsx", modify sheet("3 All changes")
putexcel A1:F1, bold
putexcel set "$tab/haryana_district_codes_1976_97.xlsx", modify sheet("4 Factories by code")
putexcel A1:W1, bold
putexcel A1:A19, bold
putexcel clear

*-------------------------------------------------------------------------------
* 5b. PDF: the same four tables, one per page, short footnotes only.
*-------------------------------------------------------------------------------
putpdf clear
putpdf begin, pagesize(A4) font("Helvetica", 10) margin(all, 0.6in)

putpdf paragraph
putpdf text ("Haryana: ASI district codes, 1976-1997"), bold font("Helvetica", 16)

* Table 1.
putpdf paragraph, spacing(before, 12pt)
putpdf text ("1. Code changes by year"), bold font("Helvetica", 12)
use `t1', clear
putpdf table t1 = data(years n_codes n_same n_renum n_new what), varnames border(all, single, gray) halign(center)
putpdf table t1(1, 1) = ("Years"), bold
putpdf table t1(1, 2) = ("Codes"), bold
putpdf table t1(1, 3) = ("Same number"), bold
putpdf table t1(1, 4) = ("New number"), bold
putpdf table t1(1, 5) = ("New district"), bold
putpdf table t1(1, 6) = ("Change"), bold
putpdf paragraph
putpdf text ("1985-86 is a transition year (factories under both old and new codes), so 1984 is compared with 1986."), font("Helvetica", 8) italic

* Table 3 on page 1 as well (the list of changes), as it explains table 1.
putpdf paragraph, spacing(before, 12pt)
putpdf text ("2. Each change: old code and new code"), bold font("Helvetica", 12)
use `t3', clear
putpdf table t3 = data(years source code_b change followed strength), varnames border(all, single, gray) halign(center)
putpdf table t3(1, 1) = ("Years"), bold
putpdf table t3(1, 2) = ("Old code"), bold
putpdf table t3(1, 3) = ("New code"), bold
putpdf table t3(1, 4) = ("Change"), bold
putpdf table t3(1, 5) = ("Factories followed"), bold
putpdf table t3(1, 6) = ("Strength"), bold
putpdf paragraph
putpdf text ("Factories followed: factories of the new code that were under the old code the year before. New district: the old code is the district it was split from. 1986-89 has no factory numbers that link years; industries are compared instead (-)."), font("Helvetica", 8) italic

* Table 2: crosswalk (landscape).
putpdf sectionbreak, landscape
putpdf paragraph
putpdf text ("3. Crosswalk: code of each district in every year"), bold font("Helvetica", 12)
use `t2', clear
local cells ""
foreach y of global crosswalk_rounds {
    local cells "`cells' cell`y'"
}
putpdf table t2 = data(district `cells'), varnames border(all, single, gray) halign(center)
putpdf table t2(., .), font("Helvetica", 8)
putpdf table t2(1, 1) = ("District"), bold font("Helvetica", 8)
local col = 2
foreach y of global crosswalk_rounds {
    putpdf table t2(1, `col') = ("`y'"), bold font("Helvetica", 8)
    local col = `col' + 1
}
putpdf paragraph
putpdf text ("Districts numbered by their code from 1991. 'in 4' = not yet a separate district; part of code 4. 1985 (transition year) not shown."), font("Helvetica", 8) italic

* Table 4: raw counts (landscape, as a picture).
putpdf pagebreak
putpdf paragraph
putpdf text ("4. Factories under each code in each year (codes as in the data)"), bold font("Helvetica", 12)
putpdf paragraph, halign(center)
putpdf image "$fig/codes_by_year_haryana_1974_97.png", width(9.3)

putpdf save "$tab/haryana_district_codes_1976_97.pdf", replace

log close report
