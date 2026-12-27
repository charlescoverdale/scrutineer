# Census profile of each polling place or division

Joins where voters live
([`sc_sa1_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_sa1_votes.md))
to who lives there
([`sc_census()`](https://charlescoverdale.github.io/scrutineer/reference/sc_census.md))
and returns, for each polling place or division, the Census profile of
the neighbourhoods its voters came from. Each SA1 counts in proportion
to the votes it cast there, so a pre-poll centre that drew voters from
across a city gets the profile of where they live, not of its own
street.

## Usage

``` r
sc_catchments(votes, census, by = c("polling_place", "division"))
```

## Arguments

- votes:

  Votes by SA1 from
  [`sc_sa1_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_sa1_votes.md).

- census:

  SA1 profiles from
  [`sc_census()`](https://charlescoverdale.github.io/scrutineer/reference/sc_census.md).

- by:

  `"polling_place"` (ordinary polling places and pre-poll centres) or
  `"division"` (all votes, including postal and other declaration
  votes).

## Value

A data frame with one row per polling place (with `year`, `state`,
`division`, `polling_place_id`, `polling_place` and `vote_type`) or per
division (`year`, `state`, `division`), then `voters` (votes from SA1s
with a Census profile), `matched` (those votes as a percentage of all
votes) and the Census measures of
[`sc_census()`](https://charlescoverdale.github.io/scrutineer/reference/sc_census.md),
each a voter-weighted average. `matched` falls where voters live in SA1s
that were empty or nearly so at the Census, such as new suburbs. Medians
(`median_age`, `household_income`) are averaged across SA1s, so they
approximate rather than equal the median of all voters.

## Details

Booths are the right unit for asking how a place's make-up relates to
its vote: their votes are counted, not estimated. The relationships are
between places, not people: a booth whose voters are more often
graduates voting Green more often does not show that the graduates did.

## Examples

``` r
votes <- data.frame(
  year = 2025, state = "VIC", division = "Wills", sa1_7 = c("2100101", "2100102"),
  polling_place_id = 1L, polling_place = "Brunswick", vote_type = "ordinary",
  votes = c(300, 100)
)
census <- data.frame(sa1_7 = c("2100101", "2100102"), degree = c(50, 10))
sc_catchments(votes, census)
```
