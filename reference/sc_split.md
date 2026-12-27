# How an excluded candidate's ballots split

How an excluded candidate's ballots split

## Usage

``` r
sc_split(flows, from, to)
```

## Arguments

- flows:

  An `sc_flows` object from
  [`sc_flows()`](https://charlescoverdale.github.io/scrutineer/reference/sc_flows.md).

- from:

  Group of the excluded candidate. It must be one the flows know, as
  must every group in `to`.

- to:

  Groups of the candidates still in the count, one entry per candidate
  (repeat a group if two of its candidates remain).

## Value

A numeric vector of shares summing to one, named by `to`.

## Examples

``` r
fl <- sc_flows(sc_stages(aec_dop[aec_dop$year == 2025, ]))
sc_split(fl, "GRN", c("ALP", "LIB"))
sc_split(fl, "ON", c("ALP", "LIB", "IND"))
```
