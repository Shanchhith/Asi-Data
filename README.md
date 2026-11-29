# ASI DATA

All Stata code for the ASI district work.

What each ASI district code means, for Haryana first, using only ASI data (no census). The ASI (Annual Survey of Industries) gives district codes but no district names, and the codes changed meaning in 1985 and again around 1990-93.

## Folders

| Folder | What | In git? |
|---|---|---|
| `code/` | Stata do-files | yes |
| `data/` | Haryana extracts made by the code | **no**: ASI microdata is confidential |
| `output/tab/`, `output/logs/` | Excel tables and Stata logs | **no** |
| `india_labor/` | Code and notes placed in Ananya's Dropbox folder `india_labor`, same sub-folders. These files are copies; the copy in `india_labor` is the one that runs, and the two are kept identical | yes |

### Code in Ananya's folder (`india_labor/`)

- `india_labor/code/KLS_13_asi_factories_by_district_haryana.do`:
  - the weighted number of factories per Haryana district code, 1974-75 to 1986-87;
  - reads `asi_clean.dta` and writes `data/asi/district_codes/factories_by_code_haryana_1974_86.xlsx` in `india_labor`.
- **To run it:** run `india_labor/code/KLS_00_preamble.do` from `~/Dropbox/india_labor`, then the do-file. It uses only his paths.
- `india_labor/data/asi/district_codes/SUMMARY_district_codes_haryana.md`: a short summary of the work so far.

## How to run

1. Open Stata (version 18).
2. Run the preamble: `do "/Users/shanchhithsinghnayak/Dropbox/Indian District hb/ASI checkup/code/00_preamble.do"`.
3. In the same session, run all steps with `do "$code/00_master.do"`.
4. To look at the data: open `code/03_look_at_haryana_by_round.do` in the Do-file Editor, select one block (one round) and run only that block.

The preamble is the only file that sets paths. A new user adds their own block there.

### Where the data is

- **Raw ASI data is not in this repo.** The code reads it straight from the shared Dropbox folders listed under "Inputs" below. Nothing is copied, and those folders are never written to.
- **The Haryana extracts are made by the code.** They go to `data/` and `output/` inside your own copy of this repo, and git ignores both.

### First run on a new computer

1. **Clone the repo anywhere.**
2. **Add your block in `code/00_preamble.do`:** copy the existing `if "`c(username)'" == ...` block and set two paths:
   - `root`: where you cloned this repo;
   - `dropbox`: your Dropbox folder, the one that holds `india_labor` and `ASI DATA`.
3. **Make sure the input files are downloaded.** Dropbox may keep them online-only; open each input file once, or mark the folders "Available offline".
4. **Create the saved datasets once.** Each step checks its dataset against the last saved copy (`cf`) before replacing it. On the very first run there is no saved copy, so that check stops with an error.
   - For each step, run it without the `cf` line and save once.
   - After that, run normally with `00_master.do`.

## Inputs (all read-only, never changed)

| File | Rounds | Where |
|---|---|---|
| `ida_U.dta`, the team's cleaned ASI plant file | 1974-86 | `~/Dropbox/india_labor/ida_effects/data/` |
| `asi_clean.dta`, the team's cleaned ASI data (step 11) | 1974-86 | `~/Dropbox/india_labor/data/asi/clean/` |
| raw ASI files `as84fbm1.TXT` ... `as94fbm1.TXT` | 1984-85 to 1994-95 | `~/Dropbox/ASI DATA/asi_1992_1997/data/raw data/asi_raw_data/summary_record/` |
| dictionaries `in8485.dic` ... `in9495.dic` | 1984-85 to 1994-95 | `~/Dropbox/ASI DATA/asi_1992_1997/data/raw data/dictionaries/` |
| `asi_93_97.dta` | 1993-97 | `~/Dropbox/ASI DATA/asi_1992_1997/data/` |

## Files

| File | What it does | Saves |
|---|---|---|
| `code/00_preamble.do` | all paths; run first | |
| `code/00_master.do` | runs 01, 01b, 01c, 02, 04, 05, 06, 07, 08, 09, 10, 11 in order | |
| `code/01_extract_haryana_asi_1974_86.do` | Haryana returns from the team file | `data/asi_haryana_returns_1974_86.dta` |
| `code/01b_extract_haryana_raw_1984_94.do` | Haryana returns from the raw 1984-95 files | `data/asi_haryana_raw_1984_94.dta` |
| `code/01c_extract_haryana_asi_1993_97.do` | Haryana returns 1993-97 | `data/asi_haryana_1993_97.dta` |
| `code/02_trace_haryana_codes_1974_86.do` | Step 1: follow plants round to round, for every code | `data/asi_haryana_plant_round_1974_86.dta`, `output/tab/trace_haryana_codes_1974_86.xlsx` |
| `code/04_code_tracker_haryana_1976_86.do` | Code tracker: code used by each unit in each round, table and chart | `data/asi_haryana_code_map_1984_86.dta`, `output/tab/code_tracker_haryana_1976_86.xlsx`, `output/fig/code_tracker_haryana_1976_86.pdf` |
| `code/05_industry_mix_haryana_1983_86.do` | Second check on the 1985 renumbering: compares the industry mix of old and new codes (no plant IDs needed) | `output/tab/industry_mix_haryana_1983_86.xlsx` |
| `code/06_trace_haryana_codes_1976_97.do` | Follows every code from each round to the next, 1976-97: which old code each code comes from (same number, renumbered, split off) | `data/asi_haryana_code_counts_1976_97.dta`, `data/asi_haryana_code_sources_1976_97.dta`, `output/tab/trace_haryana_codes_1976_97.xlsx` |
| `code/07_code_tracker_haryana_1976_97.do` | **Main result:** code of each district in every round 1976-97, table and chart | `output/tab/code_tracker_haryana_1976_97.xlsx`, `output/fig/code_tracker_haryana_1976_97.pdf` |
| `code/08_codes_by_year_haryana_1974_97.do` | Simple table: factories under each code (rows) in each year (columns), as written in the data, no matching | `output/tab/codes_by_year_haryana_1974_97.xlsx`, `output/fig/codes_by_year_haryana_1974_97.pdf` |
| `code/09_code_changes_summary_haryana_1976_97.do` | **Report to share** (Excel + PDF): code changes by year, crosswalk of each district's code in every year, every change, raw counts | `output/tab/haryana_district_codes_1976_97.xlsx`, `output/tab/haryana_district_codes_1976_97.pdf` |
| `code/10_raw_codes_by_year_haryana_1974_97.do` | Raw district codes used in each year (each column lists that year's codes, smallest first), and factories under each code | `output/tab/raw_codes_by_year_haryana_1974_97.xlsx`, `.pdf` |
| `code/11_weighted_factories_haryana_1974_86.do` | Weighted factories under each code in each year, from `asi_clean.dta`, one collapse with `[pweight = weight]`, with a total row | `output/tab/factories_by_code_haryana_1974_86.xlsx` |
| `code/03_look_at_haryana_by_round.do` | open one round at a time to look by hand (run block by block) | nothing |

## Summary

A short summary of the work so far: `india_labor/data/asi/district_codes/SUMMARY_district_codes_haryana.md`.

## Rules

Stata code follows Kotia's stata-style guide. In short:
- every path global is in `00_preamble.do`;
- every do-file starts with a `PURPOSE` header;
- a saved dataset is checked with `cf` before `save, replace`;
- graphs are saved as PDF only.
