# ASI district codes in Haryana: what has been done so far

Last updated 29 Nov 2026.

## The problem

- The ASI plant data has a district **code** for every factory, but no district **name**.
- The codes are not stable over time. When districts split, or when ASI redoes its code list, the same number can stand for a different district.
- To build a district panel, we need to know which code is which district in every year.
- We start with **Haryana**, using only our own ASI data. District history (Statoids) is used only for dates.

## Data used

| Years | File | District code field |
|---|---|---|
| 1974-75 to 1986-87 | `india_labor/data/asi/clean/asi_clean.dta` (team's cleaned data) | `dist_code` |
| 1987-88 to 1994-95 | raw ASI summary records in `ASI DATA/.../summary_record` | columns 56-57 |
| 1995-96 to 1997-98 | `ASI DATA/.../asi_93_97.dta` | middle digits of `statedistblk`; `distcode` in 1997 |

Haryana's ASI state code is 14 up to 1988-89, 6 in 1989-91, and 8 from 1991-92.

## What we did

1. **Raw codes by year** (step 10).
   - A list of the codes used in each year, plus factory counts.
   - Haryana has 10 codes in 1976-78, 12 in 1979-88, 14 in 1989-90 and 1990-91, and 16 from 1991-92.
2. **Weighted factory table** (`code/KLS_13_asi_factories_by_district_haryana.do` in this folder, output `data/asi/district_codes/factories_by_code_haryana_1974_86.xlsx`).
   - Weighted number of factories per code per year, with a state total.
   - It uses one `collapse` with the ASI multiplier as `pweight`. (A bare `[weight = ...]` in `collapse` is treated as `aweight` and gives the unweighted count, so the weight type must be `pweight`.) The multiplier is 1 for large factories surveyed every year and 2 for the 50% sample of small factories.
   - When a code's count jumps but the state total does not, the code has changed meaning.
3. **Following factories across years** (steps 04-07).
   - For each pair of years, we check where the factories under each old code show up the next year.
   - If most of them sit under one new code, the two codes are the same district. For example, 228 of 233 factories under code 12 in 1984 are under code 7 in 1986.
   - Factory IDs link years for 1976-86 and from 1989. For 1986-89 they do not, so we compare the mix of industries instead.
4. **Crosswalk** (steps 06-09).
   - Each district's code in every year from 1976 to 1997.
   - 223 of 258 year-to-year matches keep the same number.

## What we found for Haryana

| Year | What happens to the codes | Matching district history (Statoids) |
|---|---|---|
| 1979-80 | 2 new codes: 11 (split from 6) and 12 (split from 4) | Sirsa split from Hissar (1975; it gets an ASI code only in 1979) and Faridabad split from Gurgaon (Aug 1979). So most likely code 4 = Gurgaon and 12 = Faridabad (code 4 falls from 556 to 103 factories as code 12 starts with about 700), and code 6 = Hissar and 11 = Sirsa. |
| 1985-86 | Almost all codes renumbered. Same districts, new numbers (e.g. 12 → 7) | No new districts; ASI changed its list |
| 1989-90 | 2 new codes: 13 (from 1) and 14 (from 2) | 1 Nov 1989: Yamuna Nagar, Panipat, Kaithal and Rewari created |
| 1991-92 | Codes renumbered again; 16 codes in all | All four 1989 districts now have codes (12 + 4 = 16) |
| 1992-97 | No change | Panchkula (around 1994) does not get its own code by 1997 |

- **Code 16 before 1991** is a data entry error, not a district.
  - It shows up in 1982-83 (2 returns), 1983-84 (13) and 1984-85 (3).
  - The 13 factories under code 16 in 1983-84 sit mostly under codes 1, 2 and 12 in the years before and after.
  - The rule "fewer than 5 returns → missing" removes the 1982 and 1984 cases. The 1983 case (13 returns) stays.

## What is next

- Clean ASI 1987-88 to 1990-91 in the same way as `KLS_11_clean.do`, and add those years to `asi_clean.dta`.
- Extend the weighted table to 1990-91.
- Follow factories from 1990-91 to 1992-93 to reach the Brian crosswalk, which gives names from 1992-93.
- Do the same for other states.
- Harmonise census districts for 1961-1991 (Vanneman data) to 1961 boundaries.

Steps 04-10 (following factories and the crosswalk) are in the ASI-checkup project (`Dropbox/Indian District hb/ASI checkup`), which also reads raw files from `ASI DATA`. Only the weighted table (step 11, here `KLS_13`) is in `india_labor` so far.
