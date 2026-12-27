# CRAN submission comments: scrutineer (next release)

Draft. Fill in the version, the check results and the test environments before
submitting.

## R CMD check results

0 errors | 0 warnings | 0 notes

* "DataPacks", if flagged as possibly misspelled, is the name of the
  Australian Bureau of Statistics' Census product.

## Notes for the reviewer

* The examples for `sc_census()`, `sc_sa1_votes()` and `sc_booth_votes()`
  download public files from the Australian Bureau of Statistics and the
  Australian Electoral Commission. They are in `\donttest{}`, write only to a
  folder under `tempdir()`, and are wrapped in `try()` so that a network failure
  does not fail the check.
* Tests that use the network run only when `SCRUTINEER_LIVE=true` is set, so
  never on CRAN.
* Outside examples, downloads are cached in
  `tools::R_user_dir("scrutineer", "cache")`. `sc_clear_cache()` deletes
  them and `options(scrutineer.cache_dir = )` moves the cache.
