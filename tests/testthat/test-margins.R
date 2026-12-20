flows3 <- sc_as_flows(rbind(
  A = c(A = 0, B = 1, C = 1),
  B = c(A = 1, B = 0, C = 9),
  C = c(A = 1, B = 9, C = 0)
))

test_that("a two-candidate seat's effective margin is its published margin", {
  st <- sc_stages(data.frame(division = "X", count = 0, candidate = c("a", "b"),
                             party = c("ALP", "LP"), votes = c(56, 44)))
  m <- sc_margins(st, flows3)
  expect_equal(m$tcp_margin, 6)
  expect_equal(m$effective_margin, 6)
  expect_equal(m$routes, 0L)
})

test_that("a three-way seat can turn at the last three", {
  s <- seat(c(36000, 33000, 31000), c("A", "B", "C"))
  st <- sc_count(s, flows3)
  m <- sc_margins(st, flows3)
  expect_equal(m$winner, "B2")
  expect_equal(m$tcp_margin, 100 * (33000 + 0.9 * 31000) / 1e5 - 50)
  expect_equal(m$effective_margin, 100 * 1000.5 / 1e5)
  expect_equal(m$pivot_out, "B2")
  expect_equal(m$alt_winner, "C3")
})

test_that("Richmond 2025 turns at the last three, not the final count", {
  st <- st25()
  m <- sc_margins(st[st$division == "Richmond", ], sc_flows(st))
  expect_equal(round(m$tcp_margin, 1), 10.0)
  expect_equal(round(m$effective_margin, 1), 1.6)
  expect_equal(m$alt_winner_party, "GRN")
})

test_that("refits add intervals and probabilities to margins", {
  st <- st25()
  set.seed(1)
  fl <- sc_flows(st, boot = 5)
  m <- sc_margins(st[st$division %in% c("Richmond", "Clark"), ], fl)
  expect_true(all(c("effective_low", "effective_high", "early_prob", "alt_prob")
                  %in% names(m)))
  expect_true(all(m$effective_low <= m$effective_high))
  expect_true(all(m$alt_prob >= 0 & m$alt_prob <= 1))
  expect_true(all(m$early_prob >= 0 & m$early_prob <= 1))
  expect_false("alt_prob" %in% names(sc_margins(st[st$division == "Clark", ], sc_flows(st))))
  expect_error(sc_margins(st[st$division == "Clark", ], fl, level = 2), "`level`")
})
