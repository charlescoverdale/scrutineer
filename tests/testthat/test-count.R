flows3 <- sc_as_flows(rbind(
  A = c(A = 0, B = 1, C = 1),
  B = c(A = 1, B = 0, C = 9),
  C = c(A = 1, B = 9, C = 0)
))

test_that("a replay conserves votes and stops at two candidates", {
  res <- sc_count(seat(c(40, 35, 25), c("A", "B", "C")), flows3)
  tot <- tapply(res$votes, res$count, sum)
  expect_true(all(abs(tot - 100) < 1e-9))
  fin <- res[res$count == max(res$count) & !res$excluded, ]
  expect_equal(nrow(fin), 2)
})

test_that("a replay follows the flows by hand", {
  res <- sc_count(seat(c(40, 35, 25), c("A", "B", "C")), flows3)
  fin <- res[res$count == 1 & !res$excluded, ]
  expect_equal(fin$votes[fin$group == "B"], 35 + 25 * 0.9)
  expect_equal(fin$candidate[fin$elected], "B2")
})

test_that("a majority on first preferences always wins", {
  res <- sc_count(seat(c(55, 30, 15), c("A", "B", "C")), flows3)
  expect_equal(res$candidate[res$elected][1], "A1")
})

test_that("exhaustion shrinks the count", {
  res <- sc_count(seat(c(40, 35, 25), c("A", "B", "C")), flows3, exhaust = 0.4)
  expect_equal(sum(res$votes[res$count == 1]), 100 - 25 * 0.4)
})

test_that("to = 3 stops at the last three", {
  res <- sc_count(seat(c(30, 25, 20, 15, 10), c("A", "B", "C", "A", "B")),
                  flows3, to = 3)
  expect_equal(max(res$remaining[res$count == max(res$count)]), 3)
  expect_true(all(is.na(res$elected)))
})

test_that("a replay of real first preferences mostly finds the real winner", {
  st <- st25()
  fl <- sc_flows(st)
  bt <- sc_backtest(st, fl)
  expect_gt(mean(bt$winner_correct), 0.9)
  expect_gt(mean(bt$final_two_correct), 0.9)
})

test_that("sc_count rejects bad input with clear errors", {
  fl <- sc_as_flows(matrix(1, 3, 3, dimnames = list(c("ALP", "LIB", "GRN"),
                                                     c("ALP", "LIB", "GRN"))))
  seat <- data.frame(division = "X", candidate = c("A", "B", "C"),
                     group = c("ALP", "LIB", "GRN"), votes = c(40, 35, 25))
  expect_error(sc_count(seat[0, ], fl), "no rows")
  bad <- seat
  bad$votes[2] <- NA
  expect_error(sc_count(bad, fl), "no missing values")
  bad$votes[2] <- -1
  expect_error(sc_count(bad, fl), "non-negative")
  expect_error(sc_count(seat, fl, exhaust = 2), "between 0 and 1")
  expect_error(sc_count(seat, fl, exhaust = NA), "between 0 and 1")
  seat$count <- 0L
  expect_error(sc_margins(seat[0, ], fl), "no rows")
  expect_error(sc_backtest(seat[0, ], fl), "no rows")
})

test_that("a tie goes to whoever was behind at the last count that split them", {
  # Commonwealth Electoral Act 1918, section 274(9). D goes out first. Its 16
  # ballots split 8 to A, 2 to B and 6 to C, which lifts C level with B, who
  # led before.
  fl <- sc_as_flows(rbind(
    A = c(A = 0, B = 1, C = 1, D = 1), B = c(A = 1, B = 0, C = 1, D = 1),
    C = c(A = 1, B = 1, C = 0, D = 1), D = c(A = 4, B = 1, C = 3, D = 0)
  ))
  out <- function(votes, groups) {
    r <- sc_count(seat(votes, groups), fl)
    r$group[r$excluded & r$count == 2]
  }
  expect_equal(out(c(45, 24, 20, 16), c("A", "B", "C", "D")), "C")
  expect_equal(out(c(45, 20, 24, 16), c("A", "C", "B", "D")), "C")
  # Level from the start: the one listed first, whichever way round.
  expect_equal(sc_count(seat(c(40, 30, 30), c("A", "B", "C")), flows3)$group[
    sc_count(seat(c(40, 30, 30), c("A", "B", "C")), flows3)$excluded], "B")
  expect_equal(sc_count(seat(c(40, 30, 30), c("A", "C", "B")), flows3)$group[
    sc_count(seat(c(40, 30, 30), c("A", "C", "B")), flows3)$excluded], "C")
})

test_that("groups the flows never saw are refused, not guessed", {
  z <- seat(c(40, 35, 25), c("A", "TEAL", "C"))
  expect_error(sc_count(z, flows3), "TEAL")
})

test_that("only one candidate is marked elected when two share a name", {
  z <- seat(c(40, 35, 25), c("A", "B", "C"))
  z$candidate <- c("Jo Smith", "Jo Smith", "Ann")
  expect_error(sc_count(z, flows3), "more than once")
})

test_that("exhaustion comes from the counts unless told otherwise", {
  # Of the 100 ballots C and D let go, 40 stop.
  x <- data.frame(division = "X", count = rep(0:1, each = 3),
                  candidate = c("a", "b", "c", "a", "b", "c"),
                  group = c("A", "B", "C", "A", "B", "C"),
                  votes = c(300, 250, 100, 330, 280, 0),
                  transfer = c(0, 0, 0, 30, 30, -100))
  fl <- sc_flows(x, prior = 0)
  expect_equal(fl$exhaust[["C"]], 0.4)
  r <- sc_count(x[x$count == 0, ], fl)
  expect_equal(sum(r$votes[r$count == 1]), 610)
  expect_equal(sum(sc_count(x[x$count == 0, ], fl, exhaust = 0)$votes[4:6]), 650)
  expect_equal(sum(sc_count(x[x$count == 0, ], fl, exhaust = c(C = 0.1))$votes[4:6]), 640)
  expect_error(sc_count(x[1:3, ], fl, exhaust = c(0.1, 0.2)), "single share")
  expect_error(sc_count(x[1:3, ], fl, exhaust = c(ZZ = 0.1)), "ZZ")
  expect_true(all(sc_flows(st25())$exhaust == 0))
})

test_that("`to` must be a whole number", {
  expect_error(sc_count(seat(c(40, 35, 25), c("A", "B", "C")), flows3, to = 2.7),
               "whole number")
})

test_that("earlier elections predict the 2025 winners", {
  st <- sc_stages(aec_dop)
  b <- sc_backtest(st[st$year == 2025, ], sc_flows(st[st$year < 2025, ]))
  expect_equal(sum(b$winner_correct), 145)
  expect_setequal(b$division[!b$winner_correct],
                  c("Calwell", "Cowper", "Goldstein", "Melbourne", "Monash"))
})
