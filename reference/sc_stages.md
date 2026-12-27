# Tidy a distribution of preferences

Converts a distribution of preferences into one row per candidate per
count. Accepts the output of
[`readaec::get_dop()`](https://charlescoverdale.github.io/readaec/reference/get_dop.html)
as it comes, the Australian Electoral Commission's own distribution of
preferences file, the bundled
[aec_dop](https://charlescoverdale.github.io/scrutineer/reference/aec_dop.md)
data, or any data frame with the columns listed below, such as a state
electoral commission's results.

## Usage

``` r
sc_stages(x, groups = sc_party_groups())
```

## Arguments

- x:

  A data frame. Either the output of
  [`readaec::get_dop()`](https://charlescoverdale.github.io/readaec/reference/get_dop.html),
  or a data frame with columns `division`, `count` (0 for first
  preferences), `candidate` and `votes`, and optionally `year`, `state`,
  `party`, `group`, `transfer` and `elected`. Candidates in the same
  seat need distinct names.

- groups:

  Party groups used to fill the `group` column when `x` has none. See
  [`sc_party_groups()`](https://charlescoverdale.github.io/scrutineer/reference/sc_party_groups.md).

## Value

A data frame with one row per candidate per count and columns `year`,
`state`, `division`, `count`, `candidate`, `party`, `group`, `votes`,
`transfer`, `share` (percent of the votes in the count at that stage),
`remaining` (candidates still in after the count), `excluded` (`TRUE`
for the candidate excluded at that count) and `elected`.

## Details

Count 0 holds first preferences. At each later count one candidate is
excluded and their ballots are passed on. Rows for candidates excluded
at an earlier count are dropped, so each count holds the candidates
still in plus the one excluded at that count.

If `x` has no `transfer` column, transfers are worked out from the
change in each candidate's votes from one count to the next, and a
candidate who drops out of `x` at a count is taken to be excluded at it.

## Examples

``` r
st <- sc_stages(aec_dop[aec_dop$year == 2025 & aec_dop$division == "Richmond", ])
st[st$count == max(st$count) - 1, c("candidate", "party", "share")]
```
