# Census profile of every SA1

Downloads the Australian Bureau of Statistics Census General Community
Profile DataPack for Statistical Area Level 1 (SA1), from the 2021 or
the 2016 Census, and returns a profile of each SA1: who lives there,
what they studied, what language they speak at home, what they earn and
whether they rent. SA1s are the small areas (about 400 people) that the
AEC uses to say where each polling place's voters live, so these
profiles join straight onto
[`sc_sa1_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_sa1_votes.md).

## Usage

``` r
sc_census(state = "AUS", year = 2021, path = NULL, refresh = FALSE)
```

## Source

Australian Bureau of Statistics, Census of Population and Housing 2016
and 2021, General Community Profile DataPacks, CC BY 4.0.

## Arguments

- state:

  `"AUS"` for the whole country (the default), or a state or territory
  abbreviation such as `"VIC"` for a smaller download.

- year:

  Census year: 2021 (the default) or 2016. The 2026 Census will be added
  once the ABS publishes its DataPacks.

- path:

  Optional path to a DataPack zip already downloaded from
  <https://www.abs.gov.au/census/find-census-data/datapacks> (General
  Community Profile, SA1, short headers, for `year`). Skips the
  download.

- refresh:

  Download again even if the zip is in the cache.

## Value

A data frame with one row per SA1 and columns `sa1` (the 11-digit ASGS
code; `NA` for 2016, whose DataPacks carry only the 7-digit code),
`sa1_7` (the 7-digit code the AEC uses), `state`, `persons` and these
percentages: `age_65_plus`, `born_overseas`, `other_language` (a
language other than English used at home), `indigenous`, `year_12` (of
those who stated their schooling), `degree` (bachelor degree or higher,
of people 15 and over), `trade` (certificate III or IV, of people 15 and
over), `unemployment` (of the labour force), `renting` and `mortgage`
(of occupied private dwellings with a stated tenure) and `no_religion`
(of those who answered); plus `median_age` and `household_income`
(median weekly household income, AUD, in that Census's dollars).

## Details

Use the Census that matches the AEC's geography: the 2025 votes-by-SA1
file uses 2021 SA1s, and the 2019 and 2022 files use 2016 SA1s.

The national file is about 380 MB for 2021 and 310 MB for 2016; a single
state is 10 MB to 100 MB. The zip is kept in the cache folder,
`tools::R_user_dir("scrutineer", "cache")`, so it is downloaded once.
Only five tables are read from it. In 2021 they are G01 (selected person
characteristics), G02 (medians), G14 (religion), G37 (tenure) and G43
(labour force and education); in 2016 the same measures are in G01, G02,
G14, G33 and G40.

The ABS randomly adjusts small cells to protect privacy, so a single
SA1's shares are noisy. A share is left out (`NA`) when fewer than 20
people stand behind it, as are the medians of SA1s with fewer than 20
residents. The profiles are meant to be added up, as
[`sc_catchments()`](https://charlescoverdale.github.io/scrutineer/reference/sc_catchments.md)
does, not read one at a time.

## See also

[`sc_sa1_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_sa1_votes.md),
[`sc_catchments()`](https://charlescoverdale.github.io/scrutineer/reference/sc_catchments.md)

## Examples

``` r
# \donttest{
# The ACT file is about 12 MB; "AUS" is about 380 MB.
op <- options(scrutineer.cache_dir = file.path(tempdir(), "scrutineer"))
try({
  act <- sc_census("ACT")
  summary(act$degree)
})
options(op)
# }
```
