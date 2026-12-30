booth_raw <- function() {
  data.frame(
    StateAb = "VIC", DivisionID = "1", DivisionNm = "Wills",
    PollingPlaceID = c("10", "10", "10", "10", "20", "20", "20", "20", "30", "30"),
    PollingPlace = c(rep("Brunswick", 4), rep("Coburg WILLS PPVC", 4), "Empty", "Empty"),
    CandidateID = "1", Surname = c("A", "B", "C", "Informal", "A", "B", "C", "Informal", "A", "B"),
    GivenNm = c("Ann", "Bob", "Cat", "Informal", "Ann", "Bob", "Cat", "Informal", "Ann", "Bob"),
    BallotPosition = c("1", "2", "3", "999", "1", "2", "3", "999", "1", "2"),
    Elected = "N", HistoricElected = "N",
    PartyAb = c("ALP", "GRN", "NAFD", "", "ALP", "GRN", "NAFD", "", "ALP", "GRN"),
    PartyNm = "x",
    OrdinaryVotes = c("400", "350", "250", "30", "300", "500", "200", "10", "0", "0"),
    Swing = "0", stringsAsFactors = FALSE
  )
}

test_that("booth_votes_tidy drops informal votes and empty polling places", {
  b <- booth_votes_tidy(booth_raw(), 2025)
  expect_equal(nrow(b), 6)
  expect_false(any(b$candidate == "Informal Informal"))
  expect_equal(unique(b$polling_place_id), c(10L, 20L))
  expect_equal(b$candidate[1:3], c("Ann A", "Bob B", "Cat C"))
  expect_equal(unique(b$vote_type), c("ordinary", "pre-poll"))
  expect_equal(sc_group(b$party[3]), "IND")
})

test_that("booth_votes_tidy rejects an unexpected layout", {
  expect_error(booth_votes_tidy(booth_raw()[, -3], 2025), "DivisionNm")
})

test_that("sc_count counts each polling place on its own", {
  b <- booth_votes_tidy(booth_raw(), 2025)
  fl <- sc_as_flows(data.frame(from = c("IND", "IND"), to = c("ALP", "GRN"),
                               weight = c(3, 1)))
  res <- sc_count(b, fl, to = 2)
  expect_true(all(c("polling_place_id", "polling_place") %in% names(res)))
  win <- res[res$elected %in% TRUE & res$count == 1, ]
  expect_equal(win$polling_place_id, c(10L, 20L))
  # Brunswick: Cat's 250 split 3:1, Ann 587.5 v Bob 412.5
  expect_equal(win$candidate, c("Ann A", "Bob B"))
  expect_equal(res$votes[res$polling_place_id == 10 & res$count == 1 &
                           res$candidate == "Ann A"], 587.5)
  l3 <- sc_ncp(res, 3)
  expect_equal(nrow(l3), 6)
  expect_equal(l3$rank[l3$polling_place_id == 20], 1:3)
})

test_that("the AEC's files give one row per candidate with votes", {
  b <- booth_votes_tidy(read_aec(test_path("fixtures", "first-2025-nsw.csv")), 2025)
  raw <- read_aec(test_path("fixtures", "first-2025-nsw.csv"))
  raw <- raw[raw$Surname != "Informal", ]
  expect_equal(sum(b$votes), sum(as.numeric(raw$OrdinaryVotes)))
  expect_equal(length(unique(b$polling_place_id)), 3)
  expect_true("Charlotte McCABE" %in% b$candidate)
  # An unaffiliated candidate carries the code NAFD and is an independent.
  expect_equal(unique(sc_group(b$party[b$party %in% "NAFD"])), "IND")

  tcp <- booth_votes_tidy(read_aec(test_path("fixtures", "tcp-2025.csv")), 2025)
  expect_equal(nrow(tcp), 6)
  expect_setequal(unique(tcp$party), c("ALP", "GRN"))
})

test_that("the bundled polling places use the current party groups", {
  # The table was once left as it was when unaffiliated candidates moved from
  # OTH to IND.
  b <- booth_votes_tidy(read_aec(test_path("fixtures", "first-2025-nsw.csv")), 2025)
  b$group <- sc_group(b$party)
  for (id in unique(b$polling_place_id)) {
    mine <- b[b$polling_place_id == id, ]
    row <- booth_census[booth_census$polling_place_id == id &
                          booth_census$division == "Newcastle", ]
    expect_equal(nrow(row), 1)
    expect_equal(row$formal, sum(mine$votes))
    for (g in unique(sc_party_groups()$group)) {
      expect_equal(row[[paste0("fp_", tolower(g))]],
                   round(100 * sum(mine$votes[mine$group == g]) / sum(mine$votes), 2))
    }
  }
})

test_that("a candidate with no votes who is still in the count is among the last three", {
  b <- data.frame(year = 2025L, state = "ACT", division = "X", polling_place_id = 1L, polling_place = "P",
                  candidate = c("A", "B", "C", "D"), party = c("ALP", "LP", "GRN", "IND"), votes = c(5, 3, 0, 0))
  fl <- sc_as_flows(data.frame(from = "IND", to = c("ALP", "LIB", "GRN"), weight = 1))
  l3 <- sc_ncp(sc_count(b, fl, to = 3), 3)
  expect_equal(nrow(l3), 3)
  expect_equal(l3$votes, c(5, 3, 0))
})

test_that("a factor is read by its label", {
  expect_equal(unique(booth_votes_tidy(booth_raw(), factor("2025"))$year), 2025L)
  x <- data.frame(division = "X", year = 2025L, candidate = c("A", "B"), party = c("ALP", "IND"), votes = 2:1)
  to <- data.frame(division = "X", candidate = "B", group = factor("TEAL"))
  expect_equal(sc_regroup(x, to)$group, c("ALP", "TEAL"))
  x$group <- factor(c("ALP", "IND"))
  expect_equal(sc_regroup(x, to)$group, c("ALP", "TEAL"))
})
