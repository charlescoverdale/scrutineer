# Where each polling place's voters live

Downloads the AEC's count of votes by SA1 and polling place for a
federal election: for every SA1, how many of its voters voted at each
polling place, each pre-poll centre, and by post, absent, provisional or
declaration pre-poll vote. It is the bridge between election results,
which are counted by polling place, and the Census, which is counted by
area.

## Usage

``` r
sc_sa1_votes(year = 2025, refresh = FALSE)
```

## Source

Australian Electoral Commission, CC BY 4.0.

## Arguments

- year:

  Election year: 2019, 2022 or 2025.

- refresh:

  Download again even if the file is in the cache.

## Value

A data frame with columns `year`, `state`, `division`, `sa1_7` (the
7-digit SA1 code), `polling_place_id` (0 for declaration votes),
`polling_place`, `vote_type` (`"ordinary"`, `"pre-poll"` for pre-poll
voting centres, `"postal"`, `"absent"`, `"provisional"` or
`"declaration pre-poll"`) and `votes`.

SA1 codes follow the AEC's geography at the time: the 2025 file uses
2021 SA1s, which match
[`sc_census()`](https://charlescoverdale.github.io/scrutineer/reference/sc_census.md);
the 2019 and 2022 files use 2016 SA1s, and 15 per cent of those codes,
with nearly a fifth of the votes, no longer exist in 2021. Use
`sc_census(year = 2016)` with them.

## See also

[`sc_census()`](https://charlescoverdale.github.io/scrutineer/reference/sc_census.md),
[`sc_catchments()`](https://charlescoverdale.github.io/scrutineer/reference/sc_catchments.md)

## Examples

``` r
# \donttest{
op <- options(scrutineer.cache_dir = file.path(tempdir(), "scrutineer"))
try({
  v <- sc_sa1_votes(2025)
  tapply(v$votes, v$vote_type, sum)
})
options(op)
# }
```
