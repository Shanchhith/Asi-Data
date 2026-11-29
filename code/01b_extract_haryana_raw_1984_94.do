*===============================================================================*
* PURPOSE
* File: 01b_extract_haryana_raw_1984_94.do
*
* Read the raw ASI plant files for rounds 1984-85 to 1994-95 with their Stata
* dictionaries and keep Haryana, so the district codes can be followed past
* 1986 (the team file stops in 1986), through the second renumbering
* (1990-91 to 1991-92), and into the 1993-97 file.
* Unit: ASI return (one factory's report in one survey round).
* Years: rounds 1984-85 to 1994-95 (round_start = first calendar year).
* Inputs:
*   $raw_sum/as84fbm1.TXT ... as94fbm1.TXT (raw data, read-only)
*   $raw_dic/in8485.dic ... in9495.dic (column layouts and labels)
* Key steps:
*   1. Read each round with its dictionary and keep Haryana.
*   2. Append the eleven rounds.
*   3. Add the weight (mult has two hidden decimals: 200 = 2.00; no weight in
*      1987-88 and 1988-89, where the column is an empty filler) and a row key.
* Timing/identifiers:
*   Haryana's ASI state code changes: 14 up to 1988-89, 6 in 1989-90 and
*   1990-91, 8 from 1991-92 (ASI state code list; checked against the district
*   codes and plant counts in each round). In 1990-91 code 8 is another state,
*   and from 1991-92 code 6 is another state, so the code must follow the round.
*   Industry is nic70 up to 1988-89 and nic87 from 1987-88. permid is the
*   file's "permanent serial no." but does not stay with a plant across rounds,
*   so it is not used as a plant ID. rec_id is the unique key.
* Saves:
*   $data/asi_haryana_raw_1984_94.dta
*===============================================================================*

*-------------------------------------------------------------------------------
* Setup: the rounds to read, as the two-digit start year used in the file names
* (as84fbm1.TXT goes with in8485.dic).
*-------------------------------------------------------------------------------
global raw_rounds_8494 "84 85 86 87 88 89 90 91 92 93 94"

*-------------------------------------------------------------------------------
* 1. Read each round and keep Haryana. Each round is held in a temporary file.
*-------------------------------------------------------------------------------
foreach y of global raw_rounds_8494 {
    local y_next = `y' + 1
    infile using "$raw_dic/in`y'`y_next'.dic", using("$raw_sum/as`y'fbm1.TXT") clear

    * Haryana: state code 14 until 1988-89, 6 in 1989-90 and 1990-91, 8 after.
    local hr_code = cond(`y' <= 88, 14, cond(`y' <= 90, 6, 8))
    keep if stcode == `hr_code'

    generate int round_start = 1900 + `y'
    label variable round_start "Survey round (first calendar year)"
    tempfile round_`y'
    save `round_`y''
}

*-------------------------------------------------------------------------------
* 2. Append the rounds. Columns that exist only in some rounds (nic70, nic87,
*    nicframe, fill_mult, ...) are missing in the others.
*-------------------------------------------------------------------------------
clear
foreach y of global raw_rounds_8494 {
    append using `round_`y''
}

* Haryana returns per round. 1984-89 must match the earlier extract (10,556);
* 1990-94 add 1,601 + 1,651 + 1,733 + 1,949 + 2,047.
tabulate round_start
assert _N == 19537

*-------------------------------------------------------------------------------
* 3. Weight and row key.
*-------------------------------------------------------------------------------
* The weight is in mult for every round except 1987-88 and 1988-89, where the
* same columns are an empty filler (fill_mult = 0, per the dictionaries), so
* those rounds have no weight. 1984-89 weights are 1, 2 or 3; from 1990-91 they
* take any value from 1 to 3 (e.g. 238 = 2.38).
assert inlist(mult, 100, 200, 300) if inrange(round_start, 1984, 1989) & !inlist(round_start, 1987, 1988)
assert inrange(mult, 100, 300) if round_start >= 1990
assert missing(mult) & fill_mult == 0 if inlist(round_start, 1987, 1988)
generate double weight = mult / 100
label variable weight "Sampling weight (mult / 100); missing in 1987-88 and 1988-89"

label variable distcode "ASI district code"

* Row key: rounds in order, then the file's running serial number, so the
* 1984-89 rows keep the same rec_id as before 1990-94 were added.
sort round_start runslno, stable
generate long rec_id = _n
label variable rec_id "Row key: one ASI return"
isid rec_id

order rec_id round_start stcode distcode blckcode permid runslno
compress

sort rec_id
cf * using "$data/asi_haryana_raw_1984_94.dta"
save "$data/asi_haryana_raw_1984_94.dta", replace
