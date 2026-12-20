test_that("party codes map to groups", {
  expect_equal(sc_group(c("ALP", "LNP", "GVIC", "AJP", "CYA")),
               c("ALP", "LIB", "GRN", "PROG", "RIGHT"))
})

test_that("missing codes are independents and unknown codes are OTH", {
  expect_equal(sc_group(c(NA, "", "NOTAPARTY")), c("IND", "IND", "OTH"))
})

test_that("every party code in the bundled data is in the default table", {
  codes <- unique(stats::na.omit(aec_dop$party))
  expect_true(all(codes %in% sc_party_groups()$party))
})

test_that("a group table with duplicate codes is rejected", {
  g <- rbind(sc_party_groups(), data.frame(party = "ALP", group = "X"))
  expect_error(sc_group("ALP", g), "more than once")
})
