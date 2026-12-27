# Votes at every polling place

Downloads the AEC's House of Representatives results by polling place
for a federal election: first preferences for every candidate, or the
two-candidate-preferred count, at every polling place and pre-poll
voting centre. Declaration votes (postal, absent, provisional and
declaration pre-poll) are not counted by polling place and are not
included.

## Usage

``` r
sc_booth_votes(year = 2025, type = c("first", "tcp"), refresh = FALSE)
```

## Source

Australian Electoral Commission, <https://results.aec.gov.au>, licensed
under CC BY 4.0.

## Arguments

- year:

  Election year: 2016, 2019, 2022 or 2025.

- type:

  `"first"` for first preferences (eight files, one per state and
  territory, about 7 MB in all) or `"tcp"` for the
  two-candidate-preferred count (one file, about 2 MB).

- refresh:

  Download again even if the files are in the cache.

## Value

A data frame with one row per candidate per polling place and columns
`year`, `state`, `division`, `polling_place_id`, `polling_place`,
`vote_type` (`"ordinary"` or `"pre-poll"` for pre-poll voting centres),
`candidate` (given name and surname, as in
[aec_dop](https://charlescoverdale.github.io/scrutineer/reference/aec_dop.md)),
`party` (AEC party code, `"IND"` for independents), `ballot_position`
and `votes` (formal ordinary votes). Informal votes and polling places
with no formal votes are dropped.

## Details

First preferences at a polling place are the start of a count. Pass them
to
[`sc_count()`](https://charlescoverdale.github.io/scrutineer/reference/sc_count.md)
with a flow model to estimate the counts the AEC never conducts at
polling places, such as the last three:
`sc_ncp(sc_count(sc_booth_votes(), flows, to = 3), 3)`. The AEC's own
two-candidate-preferred count by polling place (`type = "tcp"`) is the
check on such estimates.

The AEC sometimes takes its results site offline and sends every visitor
to its home page, as it did in late December 2026. Files already in the
cache still work. For the rest, the Internet Archive holds copies as
they stood on the day they were saved. To read from there, set this and
then set it back to `NULL` when done:

    options(scrutineer.aec_url = "https://web.archive.org/web/2026id_/https://results.aec.gov.au")

## See also

[`sc_count()`](https://charlescoverdale.github.io/scrutineer/reference/sc_count.md)
to count each polling place,
[`sc_notional()`](https://charlescoverdale.github.io/scrutineer/reference/sc_notional.md)
to move the votes onto other boundaries.

## Examples

``` r
# \donttest{
op <- options(scrutineer.cache_dir = file.path(tempdir(), "scrutineer"))
try({
  tcp <- sc_booth_votes(2025, type = "tcp")
  head(tcp[, c("division", "polling_place", "candidate", "votes")])
})
options(op)
# }
```
