# Votes on other boundaries

Estimates how an election's votes fall on boundaries it was not counted
on: new divisions after a redistribution, state electorates, local
government areas or any other set of areas built from SA1s.

## Usage

``` r
sc_notional(
  booths,
  votes,
  regions = NULL,
  by = c("group", "party"),
  groups = sc_party_groups()
)
```

## Arguments

- booths:

  Votes by polling place, from
  [`sc_booth_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_booth_votes.md),
  with columns `division`, `polling_place_id`, `votes` and `party` or
  `group`.

- votes:

  Votes by SA1 and polling place for the same election, from
  [`sc_sa1_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_sa1_votes.md).

- regions:

  Optional data frame mapping SA1s to regions, with columns `sa1_7` (in
  the SA1 edition of `votes`: 2021 SA1s for 2025, 2016 SA1s for 2019
  and 2022) and `region`, and optionally `weight`, the share of the
  SA1's voters in that region (1 if not given; an SA1 split between
  regions has one row per region). SA1s not in `regions` are left out.
  If `NULL`, each SA1 is its own region.

- by:

  `"group"` (the default) to count by party group, or `"party"` to count
  by party code. Two candidates of the same group or party in a division
  are added together, and so are independents from different divisions
  that fall in the same region.

- groups:

  Party groups used when `booths` has no `group` column. See
  [`sc_party_groups()`](https://charlescoverdale.github.io/scrutineer/reference/sc_party_groups.md).

## Value

A data frame with one row per region per group (or party) and columns
`year`, `division` (the region), `candidate` and `group` (or `party`),
`votes` (estimated votes, fractional) and `share` (percent of the
region's votes). The AEC's votes by SA1 count every ballot, formal or
not, so `votes` runs 5 to 6 per cent above the formal vote; the shares
are shares of formal votes.

## Details

Each SA1's votes at a polling place (from
[`sc_sa1_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_sa1_votes.md))
are split in the proportions that polling place recorded (from
[`sc_booth_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_booth_votes.md)).
Declaration votes (postal, absent, provisional and declaration
pre-poll), and votes at polling places with no results, are split in the
proportions of that SA1's other votes, or of its division's polling
places when it has none. The SA1 estimates are then added up over
`regions`. The method assumes that an SA1's voters vote like the rest of
the polling place they used.

The result is a first preference count, one row per region per group (or
party), ready for
[`sc_count()`](https://charlescoverdale.github.io/scrutineer/reference/sc_count.md):
`sc_count(sc_notional(...), flows)` gives a notional
two-candidate-preferred count on the new boundaries. Pass the
two-candidate-preferred count by polling place
(`sc_booth_votes(type = "tcp")`) and `by = "party"` for the notional
two-party-preferred vote instead.

## How far out is it?

Put back into its own 150 seats, where the full count is known, the 2025
vote comes out 0.3 points from the real first preference shares on
average. The Liberals come out 0.5 points too low on average and 2.9 too
low in the worst seat (Macnamara), because the votes that are not
counted at polling places lean more to them than the SA1s' other votes
do. That is the error from declaration votes. On other boundaries,
assuming that an SA1's voters vote like the rest of their polling place
adds to it.

## See also

[`sc_count()`](https://charlescoverdale.github.io/scrutineer/reference/sc_count.md),
[`sc_booth_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_booth_votes.md),
[`sc_sa1_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_sa1_votes.md)

## Examples

``` r
booths <- data.frame(
  year = 2025, division = "Wills", polling_place_id = c(1L, 1L, 2L, 2L),
  party = c("ALP", "GRN", "ALP", "GRN"), votes = c(60, 40, 30, 70)
)
votes <- data.frame(
  year = 2025, division = "Wills", sa1_7 = c("2100101", "2100101", "2100102"),
  polling_place_id = c(1L, 0L, 2L), votes = c(100, 20, 50)
)
regions <- data.frame(sa1_7 = c("2100101", "2100102"), region = c("North", "South"))
sc_notional(booths, votes, regions)
```
