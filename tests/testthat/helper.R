seat <- function(votes, groups, division = "Test", year = 2025L) {
  data.frame(year = year, division = division,
             candidate = paste0(groups, seq_along(groups)),
             party = groups, group = groups, votes = votes,
             stringsAsFactors = FALSE)
}

st25 <- function() sc_stages(aec_dop[aec_dop$year == 2025, ])
