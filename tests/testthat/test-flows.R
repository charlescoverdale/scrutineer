test_that("the MM fit recovers known Luce weights", {
  set.seed(1)
  truth <- c(B = 0.5, C = 0.3, D = 0.2)
  rows <- list()
  for (i in 1:200) {
    s <- sort(sample(names(truth), sample(2:3, 1)))
    p <- truth[s] / sum(truth[s])
    n <- stats::rmultinom(1, 1000, p)[, 1]
    rows[[i]] <- data.frame(year = 1L, division = "d", count = i,
                            from_group = "A", to_group = s, votes = n)
  }
  tr <- do.call(rbind, rows)
  fl <- sc_flows(tr, prior = 0)
  est <- fl$weights["A", names(truth)]
  expect_equal(unname(est / sum(est)), unname(truth), tolerance = 0.01)
})

test_that("weights rows sum to one and splits sum to one", {
  fl <- sc_flows(st25())
  expect_equal(unname(rowSums(fl$weights)), rep(1, nrow(fl$weights)))
  expect_equal(sum(sc_split(fl, "ON", c("ALP", "LIB", "IND"))), 1)
})

test_that("Greens preferences favour Labor over the Liberals", {
  fl <- sc_flows(st25())
  expect_gt(sc_split(fl, "GRN", c("ALP", "LIB"))[["ALP"]], 0.7)
})

test_that("user-supplied flows are rescaled and printed", {
  fl <- sc_as_flows(data.frame(from = c("GRN", "GRN", "ALP", "ALP"),
                               to = c("ALP", "LIB", "LIB", "GRN"),
                               weight = c(80, 20, 1, 3)))
  expect_equal(unname(sc_split(fl, "GRN", c("ALP", "LIB"))), c(0.8, 0.2))
  expect_equal(unname(sc_split(fl, "ALP", c("LIB", "GRN"))), c(0.25, 0.75))
  expect_output(print(fl), "user-supplied")
  expect_error(sc_as_flows(matrix(1, 2, 2)), "row and column names")
  m <- matrix(c(0, 3, 1, 0), 2, dimnames = list(c("A", "B"), c("A", "B")))
  expect_equal(unname(sc_split(sc_as_flows(m), "A", c("A", "B"))), c(0, 1))
})

test_that("boot keeps resampled refits", {
  st <- st25()
  set.seed(1)
  fl <- sc_flows(st[st$state == "TAS", ], boot = 3)
  expect_length(fl$draws, 3)
  expect_s3_class(fl$draws[[1]], "sc_flows")
  expect_output(print(fl), "3 resampled refits")
  expect_null(sc_flows(st[st$state == "TAS", ])$draws)
  expect_error(sc_flows(st, boot = -1), "`boot`")
})
