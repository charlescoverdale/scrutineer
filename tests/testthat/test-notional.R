nb <- function() {
  data.frame(year = 2025, division = "Wills", polling_place_id = c(1L, 1L, 2L, 2L),
             party = c("ALP", "GRN", "ALP", "GRN"), votes = c(60, 40, 30, 70))
}
nv <- function() {
  data.frame(year = 2025, division = "Wills",
             sa1_7 = c("2100101", "2100101", "2100102", "2100103"),
             polling_place_id = c(1L, 0L, 2L, 0L), votes = c(100, 20, 50, 10))
}

test_that("votes split by polling place, declaration votes like the SA1", {
  r <- data.frame(sa1_7 = c("2100101", "2100102"), region = c("North", "South"))
  n <- sc_notional(nb(), nv(), r)
  north <- n[n$division == "North", ]
  expect_equal(north$votes[north$group == "ALP"], 60 + 12)
  expect_equal(north$votes[north$group == "GRN"], 40 + 8)
  south <- n[n$division == "South", ]
  expect_equal(south$votes[south$group == "GRN"], 35)
  expect_equal(sum(n$share[n$division == "South"]), 100)
})

test_that("an SA1 with only declaration votes takes its division's mix", {
  n <- sc_notional(nb(), nv())
  s3 <- n[n$division == "2100103", ]
  expect_equal(s3$votes[s3$group == "ALP"], 10 * 90 / 200)
})

test_that("weights split an SA1 between regions", {
  r <- data.frame(sa1_7 = c("2100101", "2100101"), region = c("A", "B"),
                  weight = c(0.25, 0.75))
  n <- sc_notional(nb(), nv(), r)
  expect_equal(sum(n$votes[n$division == "A"]), 30)
  expect_equal(sum(n$votes[n$division == "B"]), 90)
})

test_that("party counts and counting the notional result work", {
  n <- sc_notional(nb(), nv(), by = "party")
  expect_true("party" %in% names(n))
  fl <- sc_as_flows(data.frame(from = "ALP", to = "GRN", weight = 1))
  res <- sc_count(sc_notional(nb(), nv(), data.frame(sa1_7 = c("2100101", "2100102"),
                                                     region = "All")), fl)
  expect_equal(res$candidate[res$elected %in% TRUE][1], "ALP")
})

test_that("sc_notional rejects bad input", {
  expect_error(sc_notional(data.frame(x = 1), nv()), "sc_booth_votes")
  expect_error(sc_notional(nb(), data.frame(x = 1)), "sc_sa1_votes")
  expect_error(sc_notional(nb(), nv(), data.frame(sa1 = "1")), "`regions`")
  expect_error(sc_notional(nb(), nv(), data.frame(sa1_7 = "2100101", region = "A",
                                                  weight = -1)), "non-negative")
  expect_error(sc_notional(nb(), nv(), data.frame(sa1_7 = "9", region = "A")),
               "No SA1")
})

test_that("SA1s from the wrong edition give a warning", {
  r <- data.frame(sa1_7 = c("2100101", "2199999"), region = "A")
  expect_warning(sc_notional(nb(), nv(), r), "50% of the SA1s")
})

test_that("regions that count voters twice are refused", {
  expect_error(sc_notional(nb(), nv(), data.frame(sa1_7 = c("2100101", "2100101"),
                                                  region = c("A", "B"))), "weight")
  expect_error(sc_notional(nb(), nv(), data.frame(sa1_7 = c("2100101", "2100101"),
                                                  region = c("A", "B"), weight = 0.7)),
               "more than 1")
  expect_error(sc_notional(nb(), nv(), data.frame(sa1_7 = c("2100101", "2100101"),
                                                  region = "A", weight = 0.5)),
               "more than once")
  expect_error(sc_notional(nb(), nv(), data.frame(sa1_7 = NA, region = "A")), "missing")
})
