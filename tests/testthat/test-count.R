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
