# Clear the download cache

[`sc_census()`](https://charlescoverdale.github.io/scrutineer/reference/sc_census.md),
[`sc_sa1_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_sa1_votes.md)
and
[`sc_booth_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_booth_votes.md)
keep the files they download, so later calls read them from disk. The
Census DataPack for all of Australia is about 380 MB. `sc_clear_cache()`
deletes the files scrutineer downloaded and nothing else.

## Usage

``` r
sc_clear_cache()
```

## Value

The paths of the deleted files, invisibly.

## Details

The cache lives in `tools::R_user_dir("scrutineer", "cache")`. Set
`options(scrutineer.cache_dir = )` to use another folder.

## See also

[`sc_census()`](https://charlescoverdale.github.io/scrutineer/reference/sc_census.md),
[`sc_sa1_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_sa1_votes.md),
[`sc_booth_votes()`](https://charlescoverdale.github.io/scrutineer/reference/sc_booth_votes.md)

## Examples

``` r
op <- options(scrutineer.cache_dir = file.path(tempdir(), "scrutineer"))
sc_clear_cache()
options(op)
```
