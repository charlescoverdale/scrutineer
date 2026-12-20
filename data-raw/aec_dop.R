# Build the bundled distributions of preferences from the AEC via readaec.
# Run from the package root: Rscript data-raw/aec_dop.R

library(readaec)

years <- c(2016, 2019, 2022, 2025)

aec_dop <- do.call(rbind, lapply(years, function(y) {
  d <- as.data.frame(get_dop(y))
  d$candidate <- trimws(paste(d$given_name, d$surname))
  pc <- d[d$calculationtype == "Preference Count", ]
  tc <- d[d$calculationtype == "Transfer Count",
          c("division", "countnumber", "candidate", "calculationvalue")]
  names(tc)[4] <- "transfer"
  out <- merge(pc, tc, by = c("division", "countnumber", "candidate"))
  data.frame(
    year = as.integer(y),
    state = out$state,
    division = out$division,
    count = as.integer(out$countnumber),
    ballot_position = as.integer(out$ballotposition),
    candidate = out$candidate,
    party = ifelse(is.na(out$party) | out$party == "", NA, out$party),
    party_name = out$party_name,
    votes = as.integer(out$calculationvalue),
    transfer = as.integer(out$transfer),
    elected = out$elected == "Y",
    stringsAsFactors = FALSE
  )
}))

# Drop rows for candidates excluded at an earlier count.
aec_dop <- aec_dop[aec_dop$count == 0 | aec_dop$votes > 0 | aec_dop$transfer != 0, ]
aec_dop <- aec_dop[order(aec_dop$year, aec_dop$division, aec_dop$count,
                         -aec_dop$votes), ]
rownames(aec_dop) <- NULL

stopifnot(
  !anyNA(aec_dop$votes), !anyNA(aec_dop$transfer),
  all(tapply(aec_dop$elected, paste(aec_dop$year, aec_dop$division),
             function(e) length(unique(e)) == 2))
)

save(aec_dop, file = "data/aec_dop.rda", compress = "xz")
message(nrow(aec_dop), " rows, ", file.size("data/aec_dop.rda"), " bytes")
