# Preference transfers at each exclusion

Turns count stages into one row per exclusion per recipient: the ballots
of the excluded candidate (the bundle) and how many went to each
candidate still in the count. These are the observations
[`sc_flows()`](https://charlescoverdale.github.io/scrutineer/reference/sc_flows.md)
learns from.

## Usage

``` r
sc_transfers(x)
```

## Arguments

- x:

  A data frame of count stages, from
  [`sc_stages()`](https://charlescoverdale.github.io/scrutineer/reference/sc_stages.md).

## Value

A data frame with columns `year`, `division`, `count`, `from`,
`from_party`, `from_group`, `to`, `to_party`, `to_group`, `votes`
(ballots transferred), `bundle` (all ballots of the excluded candidate)
and `share` (percent of the bundle). Ballots that exhausted under
optional preferential voting are the gap between `bundle` and the sum of
`votes`.

## Examples

``` r
tr <- sc_transfers(sc_stages(aec_dop[aec_dop$year == 2025, ]))
head(tr[tr$from_group == "GRN", c("division", "to", "to_group", "share")])
```
