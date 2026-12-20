# Census profile of every division, 2025

The 2021 Census profile of each of the 150 divisions on the boundaries
used at the 2025 federal election, built from the AEC's count of votes
by SA1 (all votes, including postal and other declaration votes).
Because the profile is built from where voters actually live, it follows
the 2025 boundaries rather than the 2021 Census's electorates.

## Usage

``` r
division_census
```

## Format

A data frame with 150 rows and 18 columns: `year`, `state`, `division`,
`voters`, `matched` and the Census measures of
[`sc_census()`](https://charlescoverdale.github.io/scrutineer/reference/sc_census.md),
averaged over voters.

## Source

Australian Electoral Commission and Australian Bureau of Statistics,
both CC BY 4.0. See `data-raw/booth_census.R`.
