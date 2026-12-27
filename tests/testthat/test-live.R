# Reads the publishers' own files. Not run on CRAN.
live <- function() {
  skip_on_cran()
  skip_if_not(identical(Sys.getenv("SCRUTINEER_LIVE"), "true"),
              "Live tests are off (set SCRUTINEER_LIVE=true)")
  skip_if_offline()
}

test_that("votes by polling place come from the AEC, or a copy", {
  live()
  op <- options(scrutineer.cache_dir = tempfile("scrutineer"),
                scrutineer.aec_url = Sys.getenv("SCRUTINEER_AEC_URL",
                                                "https://results.aec.gov.au"))
  on.exit(options(op))
  tcp <- suppressMessages(sc_booth_votes(2025, "tcp"))
  expect_equal(length(unique(tcp$division)), 150)
  expect_true(all(table(paste(tcp$division, tcp$polling_place_id)) == 2))
})

test_that("a state's Census file gives a profile of every SA1", {
  live()
  op <- options(scrutineer.cache_dir = tempfile("scrutineer"))
  on.exit(options(op))
  p <- suppressMessages(sc_census("ACT"))
  expect_equal(unique(p$state), "ACT")
  expect_gt(sum(p$persons), 440000)
  expect_lt(sum(p$persons), 470000)
})
