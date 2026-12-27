# Census profile of every polling place and division at the 2025 federal
# election, joined to first preferences at each polling place.
# Run from the package root: Rscript data-raw/booth_census.R
#
# Sources: AEC votes by SA1 and first preferences by polling place (CC BY 4.0);
# ABS 2021 Census General Community Profile DataPack, SA1 (CC BY 4.0).
# About 390 MB of downloads, cached after the first run. Rebuild it whenever
# sc_party_groups() changes: the fp_ columns are shares by party group.

devtools::load_all()

cen <- sc_census()
groups <- c("ALP", "LIB", "NAT", "GRN", "ON", "IND", "RIGHT", "PROG", "OTH")
measures <- census_measures()

booths <- list()
divisions <- list()
for (yr in 2025) {
  votes <- sc_sa1_votes(yr)
  stopifnot(sum(votes$votes[votes$sa1_7 %in% cen$sa1_7]) / sum(votes$votes) > 0.999)

  bc <- sc_catchments(votes, cen)
  dc <- sc_catchments(votes, cen, by = "division")

  fp <- sc_booth_votes(yr)
  fp$group <- sc_group(fp$party)
  stopifnot(all(fp$group %in% groups), all(fp$party[fp$group == "OTH"] %in% sc_party_groups()$party))
  key <- paste(fp$division, fp$polling_place_id, sep = "\r")
  formal <- tapply(fp$votes, key, sum)
  share <- vapply(groups, function(g) {
    as.numeric(tapply(ifelse(fp$group == g, fp$votes, 0), key, sum))
  }, numeric(length(formal)))
  share <- round(100 * share / as.numeric(formal), 2)
  colnames(share) <- paste0("fp_", tolower(groups))
  res <- data.frame(key = names(formal), formal = as.numeric(formal), share)

  bc$key <- paste(bc$division, bc$polling_place_id, sep = "\r")
  b <- merge(bc, res, by = "key")
  # Polling places in the results but not among the votes by SA1.
  lost <- res[!res$key %in% bc$key, ]
  message(nrow(lost), " polling place(s) with ", sum(lost$formal),
          " formal vote(s) are not in the votes by SA1")
  stopifnot(sum(lost$formal) < 100)
  b$key <- NULL
  booths[[as.character(yr)]] <- b
  divisions[[as.character(yr)]] <- dc
}

tidy <- function(d, lead) {
  d[measures] <- lapply(d[measures], function(x) round(x, 2))
  d$matched <- round(d$matched, 2)
  d <- d[order(d$state, d$division, d[[lead[length(lead)]]]), ]
  rownames(d) <- NULL
  d
}
booth_census <- do.call(rbind, booths)
booth_census <- booth_census[booth_census$formal > 0, c(
  "year", "state", "division", "polling_place_id", "polling_place", "vote_type",
  "formal", paste0("fp_", tolower(groups)), "voters", "matched", measures
)]
booth_census <- tidy(booth_census, c("division", "polling_place"))
division_census <- tidy(do.call(rbind, divisions)[, c("year", "state", "division",
                                                     "voters", "matched", measures)],
                        "division")

stopifnot(
  !anyDuplicated(booth_census[c("year", "division", "polling_place_id")]),
  all(abs(rowSums(booth_census[grep("^fp_", names(booth_census))]) - 100) < 0.1),
  nrow(division_census) == 150
)
save(booth_census, file = "data/booth_census.rda", compress = "xz", version = 2)
save(division_census, file = "data/division_census.rda", compress = "xz", version = 2)
