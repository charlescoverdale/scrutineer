test_that("party codes map to groups", {
  expect_equal(sc_group(c("ALP", "LNP", "GVIC", "AJP", "CYA")),
               c("ALP", "LIB", "GRN", "PROG", "RIGHT"))
})

test_that("missing codes are independents and unknown codes are OTH", {
  expect_no_warning(g <- sc_group(c(NA, "", "XEN")))
  expect_equal(g, c("IND", "IND", "OTH"))
  expect_warning(g <- sc_group(c(NA, "ALP", "NOTAPARTY")), '"NOTAPARTY"', fixed = TRUE)
  expect_equal(g, c("IND", "ALP", "OTH"))
  expect_warning(sc_group(factor(c("Labor", "ALP"))), '"Labor"', fixed = TRUE)
  expect_warning(sc_group(paste("Party", 1:8)), "and 3 more")
})

test_that("party names that are not codes warn, as they can change who wins", {
  fl <- sc_flows(sc_stages(aec_dop[aec_dop$year == 2025, ]))
  s <- data.frame(division = "X", candidate = c("A", "B", "C"),
                  party = c("Labor", "Liberal", "Greens"), votes = c(33, 40, 27))
  expect_warning(wrong <- sc_count(s, fl), '"Labor", "Liberal", "Greens"', fixed = TRUE)
  known <- rbind(sc_party_groups(),
                 data.frame(party = s$party, group = c("ALP", "LIB", "GRN")))
  expect_no_warning(right <- sc_count(s, fl, groups = known))
  s$party <- c("ALP", "LP", "GRN")
  codes <- sc_count(s, fl)
  winner <- function(d) d$candidate[d$count == max(d$count) & d$elected %in% TRUE]
  expect_equal(winner(right), "A")
  expect_equal(right$votes, codes$votes)
  expect_equal(winner(wrong), "B")
  s$count <- 0
  s$party <- c("Labor", "LP", "GRN")
  expect_warning(sc_stages(s), '"Labor"', fixed = TRUE)
})

test_that("every party code in the bundled data is in the default table", {
  codes <- unique(stats::na.omit(aec_dop$party))
  expect_true(all(codes %in% sc_party_groups()$party))
})

test_that("a group table with duplicate codes is rejected", {
  g <- rbind(sc_party_groups(), data.frame(party = "ALP", group = "X"))
  expect_error(sc_group("ALP", g), "more than once")
})

test_that("unaffiliated and 2016 Arts Party codes are grouped", {
  expect_equal(sc_group(c("NAFD", "TAP")), c("IND", "PROG"))
})

test_that("sc_regroup moves named candidates only", {
  x <- data.frame(year = c(2022, 2025, 2025), division = "Kooyong",
                  candidate = c("Monique RYAN", "Monique RYAN", "Other PERSON"),
                  party = "IND")
  cand <- data.frame(year = 2025, division = "Kooyong", candidate = "Monique RYAN",
                     group = "TEAL")
  expect_equal(sc_regroup(x, cand)$group, c("IND", "TEAL", "IND"))
  cand$year <- NULL
  expect_equal(sc_regroup(x, cand)$group, c("TEAL", "TEAL", "IND"))
  expect_error(sc_regroup(x, data.frame(division = "K")), "`candidates`")
  expect_error(sc_regroup(x[, c("year", "division", "candidate")], cand), "`party` or a `group`")
  expect_error(sc_regroup(x, rbind(cand, cand)), "more than once")
})

test_that("every community independent is in the bundled counts", {
  d <- sc_regroup(aec_dop, community_independents)
  hit <- unique(d[d$group == "TEAL" & d$count == 0, c("year", "division")])
  expect_equal(nrow(hit), nrow(community_independents))
  expect_true(all(is.na(aec_dop$party[match(
    paste(community_independents$year, community_independents$candidate),
    paste(aec_dop$year, aec_dop$candidate))]) |
    aec_dop$party[match(paste(community_independents$year, community_independents$candidate),
                        paste(aec_dop$year, aec_dop$candidate))] %in% c("IND", "NAFD")))
})

test_that("sc_regroup warns about a name or seat it cannot find", {
  x <- aec_dop[aec_dop$year == 2025, ]
  pick <- function(division, candidate, ...) {
    data.frame(division = division, candidate = candidate, group = "LOCAL", ...)
  }
  # The AEC writes "Mandy NOLAN".
  expect_warning(y <- sc_regroup(x, pick("Richmond", "Mandy Nolan")),
                 "Mandy Nolan (Richmond)", fixed = TRUE)
  expect_false("LOCAL" %in% y$group)
  expect_warning(sc_regroup(x, pick("Richmnd", "Mandy NOLAN", year = 2025)),
                 "Mandy NOLAN (Richmnd)", fixed = TRUE)
  expect_warning(sc_regroup(x, pick("Richmond", letters[1:8])), "and 3 more")
  # Someone who missed the final two is spelt correctly
  final <- x[x$division == "Richmond" & x$party %in% c("ALP", "GRN"), ]
  expect_warning(sc_regroup(final, pick("Richmond", "Kimberly HONE")), "not in these counts")
  expect_no_warning(y <- sc_regroup(x, pick("Richmond", "Mandy NOLAN")))
  expect_equal(unique(y$candidate[y$group == "LOCAL"]), "Mandy NOLAN")
})

test_that("sc_regroup says nothing about elections and seats not in the data", {
  cand <- community_independents
  expect_no_warning(sc_regroup(aec_dop, cand))
  for (y in c(2016, 2019, 2022, 2025)) {
    x <- aec_dop[aec_dop$year == y & aec_dop$count == 0, ]
    expect_no_warning(sc_regroup(x, cand))
    for (s in split(x, x$division)) expect_no_warning(sc_regroup(s, cand))
  }
})

test_that("a list with years works on counts with none", {
  x <- sc_stages(data.frame(division = "X", count = 0, candidate = c("a", "b"),
                            party = "IND", votes = c(60, 40)))
  y <- sc_regroup(x, data.frame(year = 2026, division = "X", candidate = "a",
                                group = "LOCAL"))
  expect_equal(y$group, c("LOCAL", "IND"))
})
