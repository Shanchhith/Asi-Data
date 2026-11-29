*===============================================================================*
* PURPOSE
* File: 07_code_tracker_haryana_1976_97.do
*
* Code tracker for Haryana, all rounds 1976-77 to 1997-98: one row per
* district in the last ASI list (codes 1-16 used from 1991-92), showing the
* code that district had in every earlier round. Built by following the
* matches from step 06 backwards, round by round.
* Unit: district (row) x round.
* Years: rounds 1976, 1977, 1979-1997 (1985-86 shown but not used for links).
* Inputs:
*   $data/asi_haryana_code_sources_1976_97.dta (06): source of each code
*   $data/asi_haryana_code_counts_1976_97.dta (06): plants per code and round
* Key steps:
*   1. Start from codes 1-16 in 1997 and walk back one pair of rounds at a
*      time: the code in the earlier round is the source of the current code.
*   2. If the current code was split off from its source (a new district),
*      the district had no code of its own before that round; from then on
*      back it is shown as its parent's code with a star.
*   3. 1985-86 is only half switched, so it is shown with the 1986 code, in
*      grey and without plant counts.
*   4. Excel table and one PDF chart.
* Timing/identifiers:
*   A "?" after a code means the match from that round to the next round
*   shown is weak (06). Rows are named by their 1991-97 code.
* Saves:
*   $data/asi_haryana_code_tracker_1976_97.dta (used by step 09)
*   $tab/code_tracker_haryana_1976_97.xlsx
*   $fig/code_tracker_haryana_1976_97.pdf
*   $logs/07_code_tracker_haryana_1976_97.log
*===============================================================================*

*-------------------------------------------------------------------------------
* Setup: round pairs walked back from 1997 to 1976 (latest first), and the
* rounds shown in the chart.
*-------------------------------------------------------------------------------
#d ;
global walk_back_pairs "1996_1997 1995_1996 1994_1995 1993_1994 1992_1993
    1991_1992 1990_1991 1989_1990 1988_1989 1987_1988 1986_1987 1984_1986
    1983_1984 1982_1983 1981_1982 1980_1981 1979_1980 1977_1979 1976_1977";
global tracker_rounds_all "1976 1977 1979 1980 1981 1982 1983 1984 1985 1986
    1987 1988 1989 1990 1991 1992 1993 1994 1995 1996 1997";
#d cr

log using "$logs/07_code_tracker_haryana_1976_97.log", replace text name(tracker97)

*-------------------------------------------------------------------------------
* 1-2. Walk back. Start: one row per 1997 code. For each pair (a, b), the code
*      in round a is the source of the code in round b. Once a district has
*      been split off, it stays "inside parent" further back.
*-------------------------------------------------------------------------------
clear
set obs 16
generate byte unit = _n
generate byte code = _n
generate byte in_parent = 0
generate byte weak_step = 0
generate int round = 1997
tempfile path
save `path'

tempfile current
save `current'
foreach p of global walk_back_pairs {
    local a = substr("`p'", 1, 4)
    local b = substr("`p'", 6, 4)
    use `current', clear
    generate int round_b = `b'
    rename code code_b
    * Every current code must exist in round b (codes 1-16 exist in all rounds
    * 1991-97; earlier codes come from the matches).
    merge m:1 round_b code_b using "$data/asi_haryana_code_sources_1976_97.dta", keepusing(source relation weak) assert(match using) keep(match) nogenerate
    replace in_parent = 1 if relation == "split off"
    replace weak_step = weak
    generate byte code = source
    replace round = `a'
    keep unit code in_parent weak_step round
    save `current', replace
    append using `path'
    save `path', replace
}

* 1985-86: shown with the 1986 code (that round is only half switched).
use `path' if round == 1986, clear
replace round = 1985
append using `path'
isid unit round
sort unit round

* weak_step on a round a row is the strength of the match from round a to the
* next round; it is shown as "?" after the code. 1997 has no next round.
replace weak_step = 0 if round == 1997
bysort unit: egen byte n_weak = total(weak_step)

* Plants under the code in that round (none drawn for 1985 or for districts
* still inside their parent code, so plants are not drawn twice).
merge m:1 round code using "$data/asi_haryana_code_counts_1976_97.dta", keep(master match) nogenerate keepusing(plants)
replace plants = 0 if missing(plants)
generate plants_drawn = cond(in_parent | round == 1985, 0, plants)

generate str5 code_label = string(code) + cond(in_parent, "*", "") + cond(weak_step, "?", "")
#d ;
generate byte period = cond(round < 1979, 1, cond(round < 1985, 2,
    cond(round < 1989, 3, cond(round < 1991, 4, 5))));
label define period_lab 1 "1976-77" 2 "1979-84" 3 "1985-88" 4 "1989-90"
    5 "1991-97";
#d cr
label values period period_lab

list unit round code_label plants if inlist(round, 1977, 1984, 1986, 1988, 1990, 1991, 1997), sepby(unit) noobs
tempfile tracker_long
save `tracker_long'

* Save the tracker (one row per district and round) for the report in step 09.
preserve
    keep unit round code in_parent weak_step code_label plants
    label variable unit       "District = its code from 1991-92"
    label variable code       "ASI code of the district that round"
    label variable in_parent  "District had no code of its own yet (code is its parent's)"
    label variable weak_step  "Match from this round to the next is weak"
    label variable code_label "Code with * (inside parent) and ? (weak)"
    label variable plants     "Factories under the code that round"
    isid unit round
    sort unit round
    cf * using "$data/asi_haryana_code_tracker_1976_97.dta"
    save "$data/asi_haryana_code_tracker_1976_97.dta", replace
restore

*-------------------------------------------------------------------------------
* 4a. Excel, three sheets:
*     read_me:   what the file shows and what * and ? mean;
*     codes:     one row per district, one column per year, the ASI code;
*     factories: same layout, the number of factories under that code.
*-------------------------------------------------------------------------------
keep unit round code_label plants
generate str24 district = "District " + string(unit, "%02.0f") + " (code " + string(unit) + " in 1991-97)"
tempfile excel_long
save `excel_long'

* Sheet "codes": years as columns, named by the year.
keep district unit round code_label
reshape wide code_label, i(unit) j(round)
foreach y of global tracker_rounds_all {
    rename code_label`y' y`y'
    label variable y`y' "`y'"
}
drop unit
order district
label variable district "District"
#d ;
export excel using "$tab/code_tracker_haryana_1976_97.xlsx",
    sheet("codes") firstrow(varlabels) replace;
#d cr

* Sheet "factories": same layout, factories under the code (blank for 1985 and
* for districts still inside another code).
use `excel_long', clear
replace plants = . if strpos(code_label, "*") | round == 1985
keep district unit round plants
reshape wide plants, i(unit) j(round)
foreach y of global tracker_rounds_all {
    rename plants`y' y`y'
    label variable y`y' "`y'"
}
drop unit
order district
label variable district "District"
#d ;
export excel using "$tab/code_tracker_haryana_1976_97.xlsx",
    sheet("factories") firstrow(varlabels) sheetreplace;
#d cr

* Sheet "read_me": plain-language notes, one line per row.
clear
input str160 note
"Haryana: the ASI district code of each district in each survey year, 1976-97."
"Each row is one district. It is named by the code it has from 1991 on (the last ASI code list)."
"Sheet 'codes': the code that district has in that year. Read along a row to see its code change."
"Sheet 'factories': the number of factories (returns) under that code in that year."
"A star, e.g. 4*: the district had no code of its own yet; its factories were under code 4."
"A question mark, e.g. 7?: the link from that year to the next year is weak (few factories, or industries only)."
"1985: shown with the 1986 code; that year is only half switched, so factory counts are left blank."
"Code changes: 1979 (2 new codes), 1985 (whole list renumbered), 1989 (2 new codes), 1991 (renumbered and 2 new codes)."
"Method: the same factories are followed from year to year; where factory numbers do not work (1986-89), industries are compared."
"Made by code/07_code_tracker_haryana_1976_97.do in the ASI-checkup repository."
end
label variable note "Read me"
#d ;
export excel using "$tab/code_tracker_haryana_1976_97.xlsx",
    sheet("read_me") firstrow(varlabels) sheetreplace;
#d cr

*-------------------------------------------------------------------------------
* 4b. Chart: districts (rows) by round (columns). The number is the code the
*     district has in that round; circle size is plants. Dashed lines mark
*     1979 (new districts), 1985 (renumbering), 1989 (new districts) and 1991
*     (renumbering).
*-------------------------------------------------------------------------------
use `tracker_long', clear
generate unit_row = 17 - unit
forvalues u = 1/16 {
    label define unit_lab `=17 - `u'' "Code `u' from 1991", add
}
label values unit_row unit_lab

#d ;
twoway
    (scatter unit_row round [aweight = plants_drawn] if period == 1 & plants_drawn > 0, msymbol(circle) msize(*0.35) mcolor(gs12%60) mlcolor(gs8))
    (scatter unit_row round [aweight = plants_drawn] if period == 2 & plants_drawn > 0, msymbol(circle) msize(*0.35) mcolor(navy%35) mlcolor(navy))
    (scatter unit_row round [aweight = plants_drawn] if period == 3 & plants_drawn > 0, msymbol(circle) msize(*0.35) mcolor(orange%35) mlcolor(orange))
    (scatter unit_row round [aweight = plants_drawn] if period == 4 & plants_drawn > 0, msymbol(circle) msize(*0.35) mcolor(maroon%30) mlcolor(maroon))
    (scatter unit_row round [aweight = plants_drawn] if period == 5 & plants_drawn > 0, msymbol(circle) msize(*0.35) mcolor(forest_green%35) mlcolor(forest_green))
    (scatter unit_row round if round != 1985, msymbol(none) mlabel(code_label) mlabposition(0) mlabcolor(black) mlabsize(vsmall))
    (scatter unit_row round if round == 1985, msymbol(none) mlabel(code_label) mlabposition(0) mlabcolor(gs9) mlabsize(vsmall)),
    xline(1978, lpattern(dash) lcolor(gs8))
    xline(1984.5, lpattern(dash) lcolor(cranberry))
    xline(1988.5, lpattern(dash) lcolor(gs8))
    xline(1990.5, lpattern(dash) lcolor(cranberry))
    xlabel($tracker_rounds_all, labsize(vsmall) angle(45))
    ylabel(1(1)16, valuelabel angle(0) labsize(vsmall) nogrid)
    xtitle("Year of the ASI survey", size(small)) ytitle("")
    title("Haryana: district numbers in the ASI, 1976-97", size(medium))
    subtitle("Each row is one district; the number is its ASI code that year. Bigger circle = more factories.", size(small) margin(b+2))
    note("Grey lines (1979, 1989): new districts get new numbers. * = still part of the district with that number."
         "Red lines (1985, 1991): every district gets a new number; the districts themselves do not change."
         "1985 is in grey with no circles: that year some factories were still under their old number."
         "? = the match from that year to the next is weak (few factories, or industries alone not clear)."
         "Matched by following the same factories year to year, and by comparing industries (1986-89: industries only).", size(vsmall))
    legend(order(1 "1976-77" 2 "1979-84" 3 "1985-88" 4 "1989-90" 5 "1991-97") rows(1) size(small) position(6))
    graphregion(color(white) margin(l+4 r+2)) plotregion(color(white))
    xsize(12) ysize(8);
#d cr

graph export "$fig/code_tracker_haryana_1976_97.pdf", replace

log close tracker97
