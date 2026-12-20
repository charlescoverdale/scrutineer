# The n-candidate-preferred count

Returns each seat's vote at the stage of the count when exactly `n`
candidates remain. `n = 2` is the two-candidate-preferred count the AEC
publishes. `n = 3` is the last three, the stage at which a three-way
contest is decided.

## Usage

``` r
sc_ncp(x, n = 3)
```

## Arguments

- x:

  A data frame of count stages, from
  [`sc_stages()`](https://charlescoverdale.github.io/scrutineer/reference/sc_stages.md)
  or
  [`sc_count()`](https://charlescoverdale.github.io/scrutineer/reference/sc_count.md).

- n:

  Number of remaining candidates. Seats that never had exactly `n`
  candidates in the count are dropped.

## Value

The rows of `x` for the candidates still in at that stage, with a `rank`
column (1 is the leader).

## Examples

``` r
st <- sc_stages(aec_dop[aec_dop$year == 2025, ])
last3 <- sc_ncp(st, 3)
head(last3[, c("division", "candidate", "party", "share", "rank")])
```
