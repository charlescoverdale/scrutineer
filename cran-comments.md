# CRAN submission comments: scrutineer 0.1.0

## R CMD check results

0 errors | 0 warnings | 1 note

* This is a new submission.
* "DataPacks", flagged as possibly misspelled, is the name of the
  Australian Bureau of Statistics' Census product.
* On macOS the ORCID URL in the package help page returned 403 to the
  automated URL check; it resolves in a browser.

## Test environments

* local macOS, R 4.5.2
* win-builder, R-devel (2026-12-18 r91115 ucrt): 1 NOTE, as above

## Notes for the reviewer

* The examples for `sc_census()` and `sc_sa1_votes()` download public
  files from the Australian Bureau of Statistics (about 12 MB) and the
  Australian Electoral Commission (about 4 MB). They are in `\donttest{}`,
  write only to a folder under `tempdir()`, and are wrapped in `try()` so
  that a network failure does not fail the check. No tests use the network.
* Outside examples, downloads are cached in
  `tools::R_user_dir("scrutineer", "cache")`. `sc_clear_cache()` deletes
  them and `options(scrutineer.cache_dir = )` moves the cache.
