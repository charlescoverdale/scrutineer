test_that("Richmond 2025 last three matches the AEC distribution", {
  st <- sc_stages(aec_dop[aec_dop$year == 2025 & aec_dop$division == "Richmond", ])
  l3 <- sc_ncp(st, 3)
  expect_equal(nrow(l3), 3)
  expect_equal(l3$party, c("NP", "ALP", "GRN"))
  expect_equal(round(l3$share, 2), c(35.72, 33.76, 30.52))
})

test_that("every 2025 seat ends with two candidates whose shares sum to 100", {
  tcp <- sc_ncp(st25(), 2)
  expect_equal(nrow(tcp), 300)
  sums <- tapply(tcp$share, tcp$division, sum)
  expect_true(all(abs(sums - 100) < 1e-9))
})

test_that("federal transfers conserve every bundle", {
  tr <- sc_transfers(st25())
  agg <- stats::aggregate(votes ~ division + count + bundle, tr, sum)
  expect_equal(agg$votes, agg$bundle)
})

test_that("stages accept a plain data frame of first preferences", {
  st <- sc_stages(data.frame(division = "A", count = 0, candidate = c("x", "y"),
                             party = c("ALP", "LP"), votes = c(60, 40)))
  expect_equal(st$share, c(60, 40))
  expect_equal(st$group, c("ALP", "LIB"))
})

test_that("missing columns give a clear error", {
  expect_error(sc_stages(data.frame(division = "A")), "missing column")
})
