*===============================================================================*
* PURPOSE
* File: 06_trace_haryana_codes_1976_97.do
*
* Follow every Haryana ASI district code from one round to the next, for all
* rounds from 1976-77 to 1997-98. For each code in a round, find the code in
* the previous round that it comes from (its "source") and say whether it is
* the same number, a new number for the same district (renumbered), or a new
* district split off from an old one.
* Unit: district code x round (sources); code pair x round pair (matrix).
* Years: rounds 1976, 1977, 1979-1984, 1986-1997 (no 1975 or 1978 round;
*   1985-86 is skipped because it is only half switched to the new numbers,
*   so 1984 is compared directly with 1986).
* Inputs:
*   $data/asi_haryana_returns_1974_86.dta (01): rounds 1976-1986
*   $data/asi_haryana_raw_1984_94.dta (01b): rounds 1987-1994
*   $data/asi_haryana_1993_97.dta (01c): rounds 1995-1997
* Key steps:
*   1. One table of all returns: round, plant number, district code, industry.
*   2. For each pair of consecutive rounds, two measures for every old code x
*      new code: plant links (how many of the same plants) and industry
*      overlap (how similar the industry mix is, 0 to 1).
*   3. One-to-one matching of old codes to new codes, strongest evidence
*      first (plant links, then industry mix); extra new codes in a round
*      (new districts) are split off from their closest old code.
*   4. Relation (same number, renumbered, split off) and strength.
* Timing/identifiers:
*   Plant numbers: the team's fact_id for 1976-1986; permid / fact_id from
*   1989 on (about 85% of linked plants keep the same 4-digit industry, so the
*   links are real). permid does not follow plants in 1986-87 to 1988-89, so
*   1986->1987->1988->1989 uses industry mix only. Plant numbers that appear
*   twice in a round are not used for links.
*   Industry: NIC 1970 3-digit up to 1986; NIC 1987 3-digit from 1987 (both
*   exist in 1987-88 and 1988-89), so 1986->1987 compares NIC 1970.
*   Valid district codes: 1-12 up to 1988-89, 1-14 in 1989-90 and 1990-91,
*   1-16 from 1991-92. Other values (under 1% of returns) are keying errors.
*   Default sample (dflt == 1) for team rounds; all returns for raw rounds.
* Saves:
*   $data/asi_haryana_code_counts_1976_97.dta (plants per code and round)
*   $data/asi_haryana_code_sources_1976_97.dta (source of each code)
*   $tab/trace_haryana_codes_1976_97.xlsx
*   $logs/06_trace_haryana_codes_1976_97.log
*===============================================================================*

*-------------------------------------------------------------------------------
* Setup.
*   chain_pairs: consecutive rounds compared (first round _ second round).
*   industry_only_pairs: pairs where plant numbers do not follow plants.
*-------------------------------------------------------------------------------
#d ;
global chain_pairs "1976_1977 1977_1979 1979_1980 1980_1981 1981_1982
    1982_1983 1983_1984 1984_1986 1986_1987 1987_1988 1988_1989 1989_1990
    1990_1991 1991_1992 1992_1993 1993_1994 1994_1995 1995_1996 1996_1997";
#d cr
global industry_only_pairs "1986_1987 1987_1988 1988_1989"

log using "$logs/06_trace_haryana_codes_1976_97.log", replace text name(trace97)

*-------------------------------------------------------------------------------
* 1. One table of returns: round, plant number (pid), district code, industry.
*-------------------------------------------------------------------------------
* 1a. Team file, rounds 1976-1986, default sample. Returns whose fact_id is
*     shared with another return in the same round keep no plant number.
use fact_id year dist nic_1970_3d dflt dup_fact_year using "$data/asi_haryana_returns_1974_86.dta" if inrange(year, 1976, 1986), clear
keep if dflt == 1
generate long pid = fact_id if dup_fact_year == 0
rename year round
generate int nic70_3 = nic_1970_3d
generate int nic87_3 = .
keep round pid dist nic70_3 nic87_3
tempfile part_team
save `part_team'

* 1b. Raw files, rounds 1987-1994. NIC codes are 4-digit here.
use round_start permid distcode nic70 nic87 using "$data/asi_haryana_raw_1984_94.dta" if inrange(round_start, 1987, 1994), clear
rename (round_start distcode) (round dist)
duplicates tag round permid, generate(dup)
generate long pid = permid if dup == 0 & !missing(permid)
generate int nic70_3 = floor(nic70 / 10)
* nic87 is 0 for 3 returns in 1987-88 and 1988-89 (not coded).
generate int nic87_3 = floor(nic87 / 10) if nic87 > 0
keep round pid dist nic70_3 nic87_3
tempfile part_raw
save `part_raw'

* 1c. 1993-97 file, rounds 1995-1997. Its fact_id is the same plant number as
*     permid in the raw files (checked on 1993: 1,798 plants in both).
use year fact_id dist nic87 using "$data/asi_haryana_1993_97.dta" if inrange(year, 1995, 1997), clear
rename year round
duplicates tag round fact_id, generate(dup)
generate long pid = fact_id if dup == 0 & !missing(fact_id)
generate int nic70_3 = .
generate int nic87_3 = floor(nic87 / 10)
keep round pid dist nic70_3 nic87_3

append using `part_team' `part_raw'

* Keep valid district codes only (the number of districts in the list used
* that round). Dropped returns are keying errors or have no district.
generate byte max_code = cond(round <= 1988, 12, cond(round <= 1990, 14, 16))
generate byte bad_code = !inrange(dist, 1, max_code)
tabulate round bad_code
bysort round: egen share_bad = mean(bad_code)
assert share_bad < 0.02
drop if bad_code
drop max_code bad_code share_bad
tempfile panel
save `panel'

* Plants (returns) under each code in each round; 1985 is kept here for the
* tracker even though it is not used in the links.
contract round dist, freq(plants)
rename dist code
label variable round  "ASI round (first calendar year)"
label variable code   "ASI district code"
label variable plants "Returns under the code"
isid round code
sort round code
cf * using "$data/asi_haryana_code_counts_1976_97.dta"
save "$data/asi_haryana_code_counts_1976_97.dta", replace

*-------------------------------------------------------------------------------
* 2. For each pair of consecutive rounds (a = earlier, b = later), every old
*    code x new code gets:
*      overlap: sum over 3-digit industries of the smaller of the two codes'
*               industry shares (1 = same mix, 0 = nothing in common);
*      links:   plants with the same plant number under both codes (only where
*               plant numbers follow plants).
*-------------------------------------------------------------------------------
tempfile pairs_all
local n_done = 0
foreach p of global chain_pairs {
    local a = substr("`p'", 1, 4)
    local b = substr("`p'", 6, 4)
    local links_ok = strpos("$industry_only_pairs", "`p'") == 0
    * NIC 1987 when both rounds have it (1987 on), otherwise NIC 1970.
    local ind = cond(`a' >= 1987, "nic87_3", "nic70_3")

    * Industry shares of each code in round a and in round b.
    use round dist `ind' using `panel' if inlist(round, `a', `b') & !missing(`ind'), clear
    contract round dist `ind', freq(n)
    bysort round dist: egen code_total = total(n)
    generate share = n / code_total
    preserve
        keep if round == `a'
        keep dist `ind' share
        rename (dist share) (code_a share_a)
        tempfile shares_a
        save `shares_a'
    restore
    keep if round == `b'
    keep dist `ind' share
    rename (dist share) (code_b share_b)
    joinby `ind' using `shares_a'
    generate common = min(share_a, share_b)
    collapse (sum) overlap = common, by(code_a code_b)
    * Code pairs with no industry in common get overlap 0.
    fillin code_a code_b
    replace overlap = 0 if _fillin
    drop _fillin
    tempfile overlap_ab
    save `overlap_ab'

    * Plant links between round a and round b.
    if `links_ok' {
        use pid dist round using `panel' if round == `b' & !missing(pid), clear
        keep pid dist
        rename dist code_b
        tempfile plants_b
        save `plants_b'
        use pid dist round using `panel' if round == `a' & !missing(pid), clear
        keep pid dist
        rename dist code_a
        merge 1:1 pid using `plants_b', keep(match) nogenerate
        contract code_a code_b, freq(links)
        * Every code pair with links also has an overlap row (both codes have
        * plants in their round), so all link rows must match.
        merge 1:1 code_a code_b using `overlap_ab', assert(match using) nogenerate
        replace links = 0 if missing(links)
    }
    else {
        use `overlap_ab', clear
        generate long links = .
    }

    generate str9 pair = "`p'"
    generate int round_a = `a'
    generate int round_b = `b'
    generate byte links_ok = `links_ok'
    if `n_done' > 0 append using `pairs_all'
    save `pairs_all', replace
    local n_done = `n_done' + 1
}

use `pairs_all', clear
isid pair code_a code_b
sort round_a code_a code_b
tempfile pairs_long
save `pairs_long'

*-------------------------------------------------------------------------------
* 3. Match old codes (round a) to new codes (round b), one to one.
*    Each old code is given to one new code, strongest evidence first:
*      Pass 1, plant links: code pairs with 3+ linked plants that make up at
*        least half of the new code's linked plants, most links first.
*      Pass 2, industry mix: new codes still unmatched take the free old code
*        with the most similar industry mix, highest overlap first. In a
*        stable pair (80%+ of pass 1 matches keep their number) a code first
*        keeps its own number if that old code is free.
*      Pass 3, splits: if round b has more codes than round a (new districts),
*        the new codes left over are split off from the old code they are
*        closest to (most linked plants if 3+, else most similar industry).
*    A pair is only matched if neither code is taken yet. This stops two new
*    codes from claiming the same small old code, which is what goes wrong when
*    each new code simply takes its closest old code.
*-------------------------------------------------------------------------------
bysort pair code_b: egen links_b = total(links)
generate share_of_b = links / links_b if links_ok & links_b > 0
generate byte pass1_ok = links_ok & links >= 3 & share_of_b >= 0.5 & !missing(share_of_b)
generate byte matched = 0
generate byte pass = .

* Pass 1 (plant links), then pass 2 (industry mix). Rows are taken in order of
* evidence; a row is matched only if its old and its new code are both free.
* Before pass 2: in a stable pair (80%+ of the codes matched by plant links
* keep their number), an unmatched small code keeps its number if that old
* code is still free; tiny codes have too few plants for industry mix to
* separate them, and in a stable pair there is no reason to think they moved.
forvalues k = 1/2 {
    if `k' == 1 gsort pair -pass1_ok -links -overlap code_a code_b
    if `k' == 2 {
        bysort pair: egen pass1_same = mean(cond(pass == 1, code_a == code_b, .))
        generate byte keep_number = pass1_same >= 0.8 & !missing(pass1_same) & code_a == code_b
        gsort pair -keep_number -overlap code_a code_b
    }
    forvalues i = 1/`=_N' {
        if `k' == 1 & pass1_ok[`i'] == 0 continue
        local p  = pair[`i']
        local ca = code_a[`i']
        local cb = code_b[`i']
        quietly count if matched & pair == "`p'" & (code_a == `ca' | code_b == `cb')
        if r(N) == 0 {
            quietly replace matched = 1   in `i'
            quietly replace pass    = `k' in `i'
        }
    }
}

* Pass 3: new codes with no match (only when round b has more codes) take the
* closest old code, as a split.
bysort pair code_b: egen byte b_matched = max(matched)
generate split_score = cond(links_b >= 3 & links_ok, links, overlap)
gsort pair code_b -split_score -overlap code_a
by pair code_b: replace pass = 3 if _n == 1 & !b_matched
by pair code_b: replace matched = 1 if _n == 1 & !b_matched

* When an old code is split, the new code with the old code's own number is
* the one that continues it, and the other is the split. Passes 1-2 can give
* the old code to the larger new code instead (1979: code 12 takes most of
* code 4's plants, so pass 1 gives old 4 to new 12 and leaves new 4 as the
* split). Here the two swap roles: the continuing code is marked pass 1-2 and
* the other pass 3.
generate byte to_swap_in = pass == 3 & code_a == code_b
bysort pair code_a: egen byte swap_here = max(to_swap_in)
replace pass = 4 if swap_here & matched & inlist(pass, 1, 2) & code_b != code_a
replace pass = 1 if to_swap_in & links_ok & links_b >= 3
replace pass = 2 if to_swap_in & pass == 3
replace pass = 3 if pass == 4
drop to_swap_in swap_here

* Every old code must be used and every new code matched exactly once (pass
* 1-2) or split off (pass 3).
bysort pair code_b: egen n_matched = total(matched)
assert n_matched == 1
bysort pair code_a: egen a_used = max(matched)
assert a_used == 1

* Closest old code by each measure alone, to show where the one-to-one rule
* changed the answer.
gsort pair code_b -links -overlap code_a
by pair code_b: generate link_src = code_a[1] if links_ok & links_b > 0
gsort pair code_b -overlap code_a
by pair code_b: generate ind_src         = code_a[1]
by pair code_b: generate ind_overlap_1st = overlap[1]
by pair code_b: generate ind_overlap_2nd = overlap[2]

keep if matched
drop matched b_matched n_matched a_used pass1_ok split_score pass1_same keep_number
rename code_a source
rename links link_n
rename overlap ind_overlap
generate link_share = share_of_b
drop share_of_b
generate ind_gap = ind_overlap_1st - ind_overlap_2nd
generate str13 method = cond(pass == 1, "plant links", "industry mix")
replace method = cond(links_ok & links_b >= 3, "plant links", "industry mix") if pass == 3

*-------------------------------------------------------------------------------
* 4. Relation and strength of each match.
*    same number: matched to the old code with the same number;
*    renumbered:  matched to an old code with a different number;
*    split off:   a new district made from that old code (pass 3).
*    weak: plant links under 60% or under 5 plants; or industry mix where the
*    source is not the closest old code, or the best and 2nd best are within
*    0.05.
*-------------------------------------------------------------------------------
#d ;
generate str11 relation = cond(pass == 3, "split off",
    cond(code_b == source, "same number", "renumbered"));
generate byte weak = cond(method == "plant links",
    link_share < 0.6 | link_n < 5,
    source != ind_src | ind_gap < 0.05);
#d cr
generate byte methods_agree = link_src == ind_src if !missing(link_src)

* Plants under the new code, to read small codes with care.
rename code_b code
generate int round = round_b
merge 1:1 round code using "$data/asi_haryana_code_counts_1976_97.dta", keep(master match) assert(match using) keepusing(plants) nogenerate
drop round
rename code code_b

label variable pair            "Rounds compared (earlier_later)"
label variable round_a         "Earlier round"
label variable round_b         "Later round"
label variable code_b          "Code in the later round"
label variable source          "Code it comes from in the earlier round"
label variable relation        "same number / renumbered / split off"
label variable method          "Evidence used for the match"
label variable pass            "Matching pass (1 links, 2 industry, 3 split)"
label variable plants          "Plants under the code, later round"
label variable links_ok        "Plant numbers follow plants in this pair"
label variable links_b         "Linked plants under the new code"
label variable link_n          "Linked plants from the source"
label variable link_share      "Share of linked plants from the source"
label variable link_src        "Old code with most linked plants"
label variable ind_overlap     "Industry overlap with the source"
label variable ind_src         "Old code with most similar industry mix"
label variable ind_overlap_1st "Highest industry overlap (any old code)"
label variable ind_overlap_2nd "2nd highest industry overlap"
label variable ind_gap         "Highest minus 2nd highest overlap"
label variable methods_agree   "Closest old code is the same by links and industry"
label variable weak            "Weak evidence (see section 4)"

order pair round_a round_b code_b source relation method pass weak plants links_b link_n link_share ind_overlap ind_src ind_gap link_src methods_agree
isid round_b code_b
sort round_b code_b
cf * using "$data/asi_haryana_code_sources_1976_97.dta"
save "$data/asi_haryana_code_sources_1976_97.dta", replace

* Summary per pair: codes that keep their number, are renumbered or split off,
* and how many matches are weak.
tabulate pair relation
tabulate pair weak
list pair code_b source relation method plants link_n link_share ind_overlap ind_src if relation != "same number" | weak, sepby(pair) noobs abbreviate(9)

*-------------------------------------------------------------------------------
* 5. Excel: sources (one row per code and round) and the full pair matrix.
*-------------------------------------------------------------------------------
foreach v of varlist link_share ind_overlap ind_overlap_1st ind_overlap_2nd ind_gap {
    replace `v' = round(`v', 0.01)
}
#d ;
export excel using "$tab/trace_haryana_codes_1976_97.xlsx",
    sheet("sources") firstrow(varlabels) replace;
#d cr

use `pairs_long', clear
replace overlap = round(overlap, 0.01)
order pair round_a round_b code_a code_b links overlap links_ok
label variable links    "Plants under code_a in the earlier round and code_b in the later"
label variable overlap  "Industry overlap of code_a and code_b (0-1)"
label variable links_ok "Plant numbers follow plants in this pair"
#d ;
export excel using "$tab/trace_haryana_codes_1976_97.xlsx",
    sheet("all_code_pairs") firstrow(variables) sheetreplace;
#d cr

log close trace97
