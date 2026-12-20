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
