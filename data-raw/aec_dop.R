# Build the bundled distributions of preferences from the AEC's own files.
# Run from the package root: Rscript data-raw/aec_dop.R
#
# The files are saved in the cache folder. If the AEC's results site is
# offline, read them from the Internet Archive:
# options(scrutineer.aec_url = "https://web.archive.org/web/2026id_/https://results.aec.gov.au")

devtools::load_all()

events <- c("2016" = 20499L, "2019" = 24310L, "2022" = 27966L, "2025" = 31496L)

aec_dop <- do.call(rbind, lapply(names(events), function(y) {
  ev <- events[[y]]
  file <- sprintf("HouseDopByDivisionDownload-%d.csv", ev)
  path <- cache_download(sprintf("%s/%d/Website/Downloads/%s", aec_url(), ev, file),
                         file)
  # The title line names the election, so a wrong file cannot slip in.
  title <- readLines(path, n = 1, encoding = "UTF-8")
  stopifnot(grepl(y, title), grepl(ev, title), grepl("FinalResults", title))
  d <- read_aec(path)
  d$CalculationValue <- as.numeric(d$CalculationValue)
  id <- c("StateAb", "DivisionNm", "CountNumber", "BallotPosition")
  pc <- d[d$CalculationType == "Preference Count", ]
  tc <- d[d$CalculationType == "Transfer Count", c(id, "CalculationValue")]
  names(tc)[5] <- "transfer"
  out <- merge(pc, tc, by = id)
  stopifnot(nrow(out) == nrow(pc), nrow(pc) == nrow(tc))
  party <- trimws(out$PartyAb)
  party_name <- trimws(out$PartyNm)
  data.frame(
    year = as.integer(y),
    state = out$StateAb,
    division = out$DivisionNm,
    count = as.integer(out$CountNumber),
    ballot_position = as.integer(out$BallotPosition),
    candidate = full_name(out$GivenNm, out$Surname),
    party = ifelse(party == "", NA, party),
    party_name = ifelse(party_name == "", NA, party_name),
    votes = as.integer(out$CalculationValue),
    transfer = as.integer(out$transfer),
    elected = out$Elected == "Y",
    stringsAsFactors = FALSE
  )
}))

# Drop rows for candidates excluded at an earlier count.
aec_dop <- aec_dop[aec_dop$count == 0 | aec_dop$votes > 0 | aec_dop$transfer != 0, ]
aec_dop <- aec_dop[order(aec_dop$year, aec_dop$division, aec_dop$count,
                         -aec_dop$votes), ]
rownames(aec_dop) <- NULL

seat <- paste(aec_dop$year, aec_dop$division)
at <- paste(seat, aec_dop$count)
last <- aec_dop[aec_dop$count == ave(aec_dop$count, seat, FUN = max) &
                  aec_dop$votes > 0, ]
stopifnot(
  !anyNA(aec_dop[c("year", "state", "division", "candidate", "votes", "transfer")]),
  !any(grepl("^NA |  ", aec_dop$candidate)),
  # Every seat of each election, one winner each, who leads at the final two.
  identical(as.vector(table(unique(aec_dop[c("year", "division")])$year)),
            c(150L, 151L, 151L, 150L)),
  all(table(paste(last$year, last$division)) == 2),
  all(tapply(last$elected, paste(last$year, last$division), sum) == 1),
  all(last$votes[last$elected] > last$votes[!last$elected]),
  # No ballot is lost or created at any count.
  all(tapply(aec_dop$transfer[aec_dop$count > 0], at[aec_dop$count > 0], sum) == 0),
  all(tapply(tapply(aec_dop$votes, at, sum), sub(" [0-9]+$", "", sort(unique(at))),
             function(v) length(unique(v)) == 1)),
  # Candidates' names are unique within a seat.
  !anyDuplicated(aec_dop[aec_dop$count == 0, c("year", "division", "candidate")])
)

save(aec_dop, file = "data/aec_dop.rda", compress = "xz", version = 2)
message(nrow(aec_dop), " rows, ", file.size("data/aec_dop.rda"), " bytes")
