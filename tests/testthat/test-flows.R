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

test_that("the fit is the maximum of the likelihood", {
  # The same likelihood, maximised by a general optimiser.
  set.seed(4)
  tr <- do.call(rbind, lapply(1:60, function(i) {
    to <- sort(sample(c("B", "C", "D", "E"), 3))
    data.frame(year = 1L, division = "d", count = i, from_group = "A", to_group = to,
               votes = stats::rmultinom(1, 500, c(B = 4, C = 3, D = 2, E = 1)[to])[, 1])
  }))
  loglik <- function(par) {
    w <- exp(c(B = 0, C = par[1], D = par[2], E = par[3]))
    p <- w[tr$to_group] / stats::ave(w[tr$to_group], tr$count, FUN = sum)
    -sum(tr$votes * log(p))
  }
  o <- stats::optim(c(0, 0, 0), loglik, method = "BFGS",
                    control = list(reltol = 1e-14))
  est <- sc_flows(tr, prior = 0)$weights["A", c("B", "C", "D", "E")]
  expect_equal(unname(log(est[-1] / est[1])), o$par, tolerance = 1e-4)
})

test_that("spread finds how far seats differ, not how few ballots they have", {
  sim <- function(sd, n) {
    do.call(rbind, lapply(1:400, function(i) {
      w <- c(B = 3, C = 2, D = 1) * exp(stats::rnorm(3, 0, sd))
      data.frame(year = 1L, division = paste0("d", i), count = 1L, from_group = "A",
                 to_group = names(w), votes = stats::rmultinom(1, n, w)[, 1])
    }))
  }
  set.seed(2)
  expect_equal(sc_flows(sim(0.3, 5000), prior = 0)$spread[["A"]], 0.3, tolerance = 0.1)
  expect_lt(sc_flows(sim(0, 5000), prior = 0)$spread[["A"]], 0.05)
})

test_that("refits cover the same groups as the full fit", {
  st <- st25()
  set.seed(1)
  fl <- sc_flows(st[st$state %in% c("TAS", "NT"), ], boot = 5)
  for (d in fl$draws) {
    expect_identical(dimnames(d$weights), dimnames(fl$weights))
    expect_equal(unname(rowSums(d$weights)), rep(1, nrow(d$weights)))
    expect_true(all(is.finite(d$weights)))
  }
})

test_that("flows that cannot be right are refused", {
  pair <- function(...) data.frame(from = c("A", "A", "B"), to = c("B", "C", "A"), ...)
  expect_error(sc_as_flows(pair(weight = c(1, NA, 1))), "weight")
  expect_error(sc_as_flows(pair(weight = c(1, Inf, 1))), "weight")
  expect_error(sc_as_flows(pair(weight = c("1", "2", "3"))), "weight|number")
  expect_error(sc_as_flows(data.frame(from = c("A", "A"), to = "B", weight = 1:2)),
               "more than once")
  expect_error(sc_split(sc_flows(st25()), "GRN", c("ALP", "TEAL")), "TEAL")
  expect_error(sc_flows(data.frame(a = 1)), "missing column")
  tr <- sc_transfers(st25())
  tr$votes[1] <- -5
  expect_error(sc_flows(tr), "negative")
})

test_that("a fit that has not settled says so", {
  expect_warning(sc_flows(st25(), max_iter = 2), "not settled")
})
