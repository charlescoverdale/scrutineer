# Replay a preferential count

Runs a full preferential count from first preference votes, or from any
later stage of a count, passing each excluded candidate's ballots on
with a flow model from
[`sc_flows()`](https://charlescoverdale.github.io/scrutineer/reference/sc_flows.md).
The lowest candidate is excluded at each count until `to` candidates
remain.

## Usage

``` r
sc_count(x, flows, to = 2, exhaust = NULL, groups = sc_party_groups())
```

## Arguments

- x:

  A data frame with one row per candidate per seat and columns
  `division`, `candidate` and `votes`, plus `party` or `group`, and
  optionally `year` and `state`. If `x` holds several counts per seat
  (for example the output of
  [`sc_stages()`](https://charlescoverdale.github.io/scrutineer/reference/sc_stages.md)),
  the replay starts from each seat's first count, using the candidates
  still in at that count.

- flows:

  An `sc_flows` object from
  [`sc_flows()`](https://charlescoverdale.github.io/scrutineer/reference/sc_flows.md).

- to:

  Number of candidates left when the count stops. The default, 2, gives
  the two-candidate-preferred count.

- exhaust:

  Share of each bundle that exhausts instead of transferring, for
  optional preferential voting (as at New South Wales elections). A
  single number, or a vector named by group. The default, `NULL`, takes
  the shares seen in the counts `flows` was fitted on, which are 0 for
  federal elections because they use full preferential voting.

- groups:

  Party groups used when `x` has a `party` column but no `group` column.
  See
  [`sc_party_groups()`](https://charlescoverdale.github.io/scrutineer/reference/sc_party_groups.md).

## Value

A data frame of count stages in the format of
[`sc_stages()`](https://charlescoverdale.github.io/scrutineer/reference/sc_stages.md).
Votes are fractional because transfers follow estimated proportions.
`elected` marks the leader at the final count when `to` is 2 or 1.

## Details

Use it to estimate counts the electoral commission never conducted: the
last three at a polling place, a seat on new boundaries, or a seat after
a swing in first preferences.

Each seat is counted separately; if `x` has a `polling_place_id` column
(as from
[`sc_booth_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_booth_votes.md)),
each polling place is.

Ties for last place follow section 274(9) of the Commonwealth Electoral
Act 1918: out goes the candidate who was behind at the last count at
which one of the tied candidates was behind the others. Where they have
been level throughout, the Act draws lots; `sc_count()` takes the one
listed first in `x`, so that the same data always give the same answer.

## Examples

``` r
fl <- sc_flows(sc_stages(aec_dop[aec_dop$year == 2025, ]))
seat <- data.frame(
  division = "Example",
  candidate = c("Labor", "Liberal", "Greens", "One Nation", "Independent"),
  group = c("ALP", "LIB", "GRN", "ON", "IND"),
  votes = c(30, 32, 18, 12, 8)
)
res <- sc_count(seat, fl)
res[res$count == max(res$count), c("candidate", "share", "elected")]
```
