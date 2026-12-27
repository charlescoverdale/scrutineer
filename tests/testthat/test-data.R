test_that("the bundled counts give the published results", {
  # Seats won, from the AEC's results pages for each election.
  won <- unique(aec_dop[aec_dop$elected, c("year", "division", "party")])
  side <- ifelse(won$party %in% "ALP", "Labor",
                 ifelse(won$party %in% c("LP", "LNP", "NP", "CLP"), "Coalition", "Other"))
  n <- function(s) as.vector(table(factor(won$year[side == s])))
  expect_equal(n("Labor"), c(69, 68, 77, 94))
  expect_equal(n("Coalition"), c(76, 77, 58, 43))
  expect_equal(n("Other"), c(5, 6, 16, 13))
})

test_that("no ballot is lost or created at any count", {
  st <- sc_stages(aec_dop)
  tot <- tapply(st$votes, paste(st$year, st$division, st$count), sum)
  seat <- sub(" [0-9]+$", "", names(tot))
  expect_true(all(tapply(tot, seat, function(v) length(unique(v))) == 1))
  moved <- tapply(st$transfer, paste(st$year, st$division, st$count), sum)
  expect_true(all(moved == 0))
})

test_that("the bundled Census tables cover every division", {
  expect_setequal(division_census$division,
                  unique(aec_dop$division[aec_dop$year == 2025]))
  expect_setequal(booth_census$division, division_census$division)
  expect_false(anyDuplicated(booth_census[c("division", "polling_place_id")]) > 0)
  fp <- booth_census[grep("^fp_", names(booth_census))]
  expect_setequal(toupper(sub("^fp_", "", names(fp))), unique(sc_party_groups()$group))
})
