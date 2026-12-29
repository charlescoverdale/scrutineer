flows3 <- sc_as_flows(rbind(
  A = c(A = 0, B = 1, C = 1),
  B = c(A = 1, B = 0, C = 9),
  C = c(A = 1, B = 9, C = 0)
))

test_that("a two-candidate seat's effective margin is its published margin", {
  st <- sc_stages(data.frame(division = "X", count = 0, candidate = c("a", "b"),
                             party = c("ALP", "LP"), votes = c(56, 44)))
  m <- sc_margins(st, sc_flows(st25()))
  expect_equal(m$tcp_margin, 6)
  expect_equal(m$effective_margin, 6)
  expect_equal(m$pivot_remaining, 2L)
  expect_true(is.na(m$pivot_out))
  expect_equal(m$alt_winner, "b")
  expect_equal(m$alt_share, 50)
})

test_that("a three-way seat can turn at the last three", {
  s <- seat(c(36000, 33000, 31000), c("A", "B", "C"))
  st <- sc_count(s, flows3)
  m <- sc_margins(st, flows3)
  expect_equal(m$winner, "B2")
  expect_equal(m$tcp_margin, 100 * (33000 + 0.9 * 31000) / 1e5 - 50)
  # B and C are 2,000 apart: moving 1,000 votes from B to C ties them.
  expect_equal(m$effective_margin, 1)
  expect_equal(m$effective_votes, 1000)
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

test_that("margins match a separate solver that tries every order", {
  ref <- utils::read.csv(test_path("fixtures", "margins-glpk.csv"))
  years <- if (identical(Sys.getenv("NOT_CRAN"), "true")) unique(ref$year) else 2025
  for (y in years) {
    st <- sc_stages(aec_dop[aec_dop$year == y, ])
    m <- sc_margins(st, sc_flows(st))
    r <- ref[ref$year == y, ]
    expect_equal(m$division, r$division)
    expect_length(m$effective_votes, nrow(r))
    expect_lt(max(abs(m$effective_votes - r$votes)), 0.001)
  }
})

test_that("margins agree with those worked out from every ballot", {
  # New South Wales 2015, where the ballots were published: see
  # data-raw/nsw_2015.R. Preferences were optional.
  party <- c(LAB = "ALP", CLP = "ALP", LIB = "LIB", NP = "NAT", GRN = "GRN",
             IND = "IND", NLT = "OTH", CDP = "RIGHT", ACP = "RIGHT",
             ORP = "RIGHT", AJP = "PROG", SA = "PROG", UP = "OTH")
  d <- utils::read.csv(gzfile(test_path("fixtures", "nsw-2015-counts.csv.gz")),
                       na.strings = character())
  true <- utils::read.csv(test_path("fixtures", "nsw-2015-margins.csv"))
  d$group <- party[d$party]
  st <- sc_stages(d)
  m <- sc_margins(st, sc_flows(st))
  expect_equal(m$division, true$division)

  published <- floor(m$tcp_votes)
  truly <- m$division[true$true_margin < published - 1]
  found <- m$division[m$pivot_remaining > 2]
  expect_equal(truly, c("Ballina", "Heffron", "Lismore", "Maitland", "Willoughby"))
  expect_true(all(c("Ballina", "Heffron", "Maitland", "Willoughby") %in% found))
  expect_lte(length(setdiff(found, truly)), 1)
  expect_lt(mean(abs(m$effective_votes - true$true_margin)), 25)
  # Averages can put the answer out either way: ?sc_margins gives these.
  low <- m$effective_votes < true$true_margin - 1
  expect_equal(m$division[low], c("Davidson", "Heffron", "Maitland", "Willoughby"))
  at <- function(d) round(c(m$effective_votes[m$division == d],
                            true$true_margin[true$division == d]))
  expect_equal(at("Heffron"), c(5385, 5824))
  expect_equal(at("Lismore"), c(1172, 209))
})

test_that("no shift can beat the published margin by coming back to it", {
  st <- sc_stages(aec_dop)
  for (y in c(2022, 2025)) {
    x <- st[st$year == y, ]
    m <- sc_margins(x, sc_flows(x))
    expect_true(all(m$effective_margin <= m$tcp_margin + 1e-9))
    early <- m[m$pivot_remaining > 2, ]
    expect_gt(nrow(early), 30)
    expect_length(early$alt_runner_up, nrow(early))
    expect_length(early$tcp_votes, nrow(early))
    # The new final two is never the real one.
    expect_false(any(early$alt_winner == early$runner_up &
                       early$alt_runner_up == early$winner))
    expect_false(any(early$alt_winner == early$winner))
    expect_true(all(early$alt_share >= 50 - 1e-6))
    expect_true(all(early$effective_votes < early$tcp_votes))
    late <- m[m$pivot_remaining == 2, ]
    expect_equal(late$effective_margin, late$tcp_margin)
  }
})

test_that("moving the votes sc_margins() finds changes the winner", {
  # Seats that turn at the last three with room to spare at the final count.
  # The cheapest way to make a candidate last is then to bring them down to a
  # level where the votes they lose lift everyone below up to that same level.
  # One vote short of the answer changes nothing; one more elects `alt_winner`.
  st <- st25()
  fl <- sc_flows(st)
  m <- sc_margins(st, fl, max_remaining = 3)
  m <- m[m$pivot_remaining == 3 & m$alt_share > 50.1, ]
  expect_gt(nrow(m), 10)
  for (i in seq_len(nrow(m))) {
    z <- st[st$division == m$division[i] & st$count == m$pivot_count[i] & !st$excluded, ]
    out <- z$candidate == m$pivot_out[i]
    gap <- function(level) {
      (z$votes[out] - level) - sum(pmax(level - z$votes[!out], 0))
    }
    level <- stats::uniroot(gap, range(z$votes), tol = 1e-9)$root
    shift <- z$votes[out] - level
    expect_equal(m$effective_votes[i], shift, tolerance = 1e-6)
    winner <- function(extra) {
      raised <- pmax(z$votes, level)
      raised[out] <- level
      raised[out] <- raised[out] - extra
      # The other side of the extra vote goes to a candidate already lifted.
      low <- which(!out & z$votes < level)[1]
      raised[low] <- raised[low] + extra
      z$votes <- raised
      r <- sc_count(z, fl)
      r$candidate[r$elected %in% TRUE & r$count == max(r$count)]
    }
    expect_equal(winner(1), m$alt_winner[i])
    expect_equal(winner(-1), m$winner[i])
  }
})

test_that("looking further back can only shrink the margin", {
  st <- st25()
  fl <- sc_flows(st)
  s <- st[st$division %in% c("Calwell", "Fowler", "Grey", "Monash"), ]
  e <- vapply(3:5, function(n) sc_margins(s, fl, max_remaining = n)$effective_margin,
              numeric(4))
  expect_true(all(diff(t(e)) <= 1e-9))
})

test_that("votes and shares give the same margin in points", {
  st <- st25()
  fl <- sc_flows(st)
  r <- st[st$division == "Richmond", ]
  q <- r
  q$votes <- q$share
  q$transfer <- NULL
  expect_equal(sc_margins(q, fl)$effective_margin, sc_margins(r, fl)$effective_margin)
})

test_that("sc_margins refuses counts it cannot search", {
  st <- st25()
  fl <- sc_flows(st)
  s <- st[st$division == "Richmond", ]
  expect_error(sc_margins(s[s$remaining >= 3, ], fl), "not two")
  expect_error(sc_margins(s[s$remaining != 3, ], fl), "Is a count missing")
  expect_error(sc_margins(s, flows3), "no preferences to or from")
  expect_error(sc_margins(s, fl, max_remaining = 2), "3 or more")
  expect_error(sc_margins(s, fl, max_remaining = NA), "whole number")
})
