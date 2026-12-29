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

test_that("the AEC's own file gives the bundled counts", {
  raw <- read_aec(test_path("fixtures", "dop-2022.csv"))
  st <- sc_stages(raw)
  mine <- sc_stages(aec_dop[aec_dop$year == 2022 & aec_dop$division == "La Trobe", ])
  k <- function(d) d[order(d$count, d$candidate), ]
  expect_equal(k(st)$votes, k(mine)$votes)
  expect_equal(k(st)$candidate, k(mine)$candidate)
  expect_equal(k(st)$group, k(mine)$group)
  expect_equal(sc_transfers(st)$votes, sc_transfers(mine)$votes)
  raw$CountNumber[5] <- "x"
  expect_error(sc_stages(raw), "countnumber")
})

test_that("a candidate with one name is not given another", {
  expect_true("ABHIMANYU KUMAR" %in% aec_dop$candidate)
  expect_false(any(grepl("^NA |  | NA$", aec_dop$candidate)))
  expect_equal(full_name(c(NA, "", "Jo"), c("KUMAR", "JOSHUA", "NA")),
               c("KUMAR", "JOSHUA", "Jo NA"))
})

test_that("transfers are worked out when the counts do not give them", {
  st <- st25()
  s <- aec_dop[aec_dop$year == 2025 & aec_dop$division == "Fowler", ]
  full <- sc_transfers(sc_stages(s))
  s$transfer <- NULL
  k <- function(d) {
    d <- d[order(d$count, d$to), c("count", "from", "to", "votes", "bundle")]
    rownames(d) <- NULL
    d
  }
  expect_equal(k(sc_transfers(sc_stages(s))), k(full))
  # The same when the excluded candidate's row is missing.
  expect_equal(k(sc_transfers(sc_stages(s[s$votes > 0, ]))), k(full))
})

test_that("counts with repeated or impossible rows are refused", {
  s <- data.frame(division = "X", count = c(0, 0, 0), candidate = c("a", "b", "b"),
                  party = c("ALP", "LP", "LP"), votes = c(40, 35, 25))
  expect_error(sc_stages(s), "more than once")
  s$candidate <- c("a", "b", "c")
  s$votes[1] <- NA
  expect_error(sc_stages(s), "votes")
  expect_error(sc_ncp(st25(), 2.5), "whole number")
})

test_that("a count that skips a stage or gains ballots gives a warning", {
  r <- aec_dop[aec_dop$year == 2025 & aec_dop$division == "Richmond", ]
  expect_no_warning(sc_stages(r))
  expect_warning(sc_stages(r[r$count != 2, ]), "Richmond goes from count 1 to count 3")
  grown <- r
  i <- which(grown$count == 3 & grown$votes > 0)[1]
  grown$votes[i] <- grown$votes[i] + 5000
  expect_warning(sc_stages(grown), "rise from 104,952 to 109,952 at count 3")
  both <- rbind(r, transform(r, division = "Copy"))
  expect_warning(sc_stages(both[both$count != 2, ]), "1 other contest")
})

test_that("real counts, rounded shares and ballots running out pass", {
  expect_no_warning(st <- sc_stages(aec_dop))
  st$votes <- round(st$share, 1)
  st$transfer <- NULL
  expect_no_warning(sc_stages(st))
  s <- data.frame(division = "X", count = c(0, 0, 0, 1, 1), candidate = c("a", "b", "c", "a", "b"),
                  party = "IND", votes = c(45, 35, 20, 50, 40))
  expect_no_warning(sc_stages(s))
  expect_no_warning(sc_stages(s[0, ]))
  expect_no_warning(sc_stages(s[s$count == 0, ]))
})
