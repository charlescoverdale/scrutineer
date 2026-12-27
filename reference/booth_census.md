# Census profile and first preferences of every polling place, 2025

One row per polling place and pre-poll voting centre at the 2025 federal
election: its first preference votes by party group, and the 2021 Census
profile of the neighbourhoods its voters came from. The profile weights
each SA1 by the votes it cast at that polling place, using the AEC's
count of votes by SA1, so a pre-poll centre gets the profile of the
places its voters came from across its region. Built with
[`sc_sa1_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_sa1_votes.md),
[`sc_census()`](https://charlescoverdale.github.io/scrutineer/reference/sc_census.md)
and
[`sc_catchments()`](https://charlescoverdale.github.io/scrutineer/reference/sc_catchments.md);
see `data-raw/booth_census.R`.

## Usage

``` r
booth_census
```

## Format

A data frame with 8,912 rows and 31 columns:

- year:

  Election year (2025).

- state:

  State or territory abbreviation.

- division:

  Electoral division.

- polling_place_id:

  AEC polling place identifier. Most numbers carry over from one
  election to the next, but the place behind one can be renamed or
  moved.

- polling_place:

  Polling place name.

- vote_type:

  `"ordinary"` (election-day polling place) or `"pre-poll"` (pre-poll
  voting centre).

- formal:

  Formal ordinary votes counted there.

- fp_alp, fp_lib, fp_nat, fp_grn, fp_on, fp_ind, fp_right, fp_prog,
  fp_oth:

  First preference share by party group (percent of formal votes); see
  [`sc_party_groups()`](https://charlescoverdale.github.io/scrutineer/reference/sc_party_groups.md).

- voters:

  Votes from SA1s with a Census profile.

- matched:

  Those votes as a percentage of all votes cast there.

- median_age, age_65_plus, born_overseas, other_language, indigenous,
  year_12, degree, trade, unemployment, household_income, renting,
  mortgage, no_religion:

  Census measures, as described in
  [`sc_census()`](https://charlescoverdale.github.io/scrutineer/reference/sc_census.md),
  averaged over voters.

## Source

Australian Electoral Commission (votes by SA1, first preferences by
polling place) and Australian Bureau of Statistics (2021 Census General
Community Profile DataPack), both CC BY 4.0.

## Details

Relationships in this table are between places, not people, and a
neighbourhood's profile includes residents who did not vote.
