# Community independents funded by Climate 200, 2022 and 2025

The independent candidates for the House of Representatives that Climate
200 listed as candidates it supported at the 2022 and 2025 federal
elections, with their names and seats as in
[aec_dop](https://charlescoverdale.github.io/scrutineer/reference/aec_dop.md),
in the group `TEAL`. Pass it to
[`sc_regroup()`](https://charlescoverdale.github.io/scrutineer/reference/sc_regroup.md)
to estimate their preference flows apart from other independents.

## Usage

``` r
community_independents
```

## Format

A data frame with 53 rows (19 for 2022, 34 for 2025) and 5 columns:
`year`, `state`, `division`, `candidate` and `group` (`"TEAL"`).

## Source

Climate 200's published list of supported candidates, as archived on 3
May 2022 and 30 April 2025, via the tables on the Wikipedia page
"Climate 200"; matched to AEC candidate names. See
`data-raw/community_independents.R`.

## Details

Funding by Climate 200 is used as an observable marker of a "community"
or "teal" independent; it is not a claim about any candidate's views.
Rebekha Sharkie (Mayo), also supported, is left out because she stood
for Centre Alliance. No list for 2019 could be verified, so 2019
independents stay in `IND`.
