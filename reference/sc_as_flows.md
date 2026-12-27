# Build a flow model from your own assumptions

Turns a matrix of weights into an `sc_flows` object, so a count can be
replayed under assumed preference flows instead of estimated ones, for
example "Greens preferences split 80:20 to Labor".

## Usage

``` r
sc_as_flows(weights)
```

## Arguments

- weights:

  Either a data frame with columns `from`, `to` and `weight`, or a
  numeric matrix with row and column names (rows are the group of the
  excluded candidate, columns the receiving group). Weights are
  relative: each `from` group's weights are rescaled to sum to one. A
  pair not given gets a weight of zero; a group given no weights at all
  splits in proportion to the column totals. Zero means the group gets
  nothing while anyone else is left to take the ballots.

## Value

An object of class `sc_flows`.

## Examples

``` r
fl <- sc_as_flows(data.frame(
  from   = c("GRN", "GRN", "ALP", "ALP", "LIB", "LIB"),
  to     = c("ALP", "LIB", "GRN", "LIB", "ALP", "GRN"),
  weight = c(80,    20,    85,    15,    70,    30)
))
sc_split(fl, "GRN", c("ALP", "LIB"))
```
