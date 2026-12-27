# The 2015 New South Wales Legislative Assembly election, counted from its
# ballots, to test sc_margins() against known answers.
#
# Blom, M., Stuckey, P. J. and Teague, V. J. (2018), "Computing the margin of
# victory in preferential parliamentary elections", E-Vote-ID 2018, worked out
# the smallest number of ballots that would have changed the winner in each of
# the 93 seats, from every ballot cast. doi:10.1007/978-3-030-00419-4_1.
# They published the ballots and their results at
# https://github.com/michelleblom/margin-irv.
#
# This script counts the ballots, seat by seat, and saves the votes at every
# count with their answers beside them. No ballots are kept.
# Run from the package root: Rscript data-raw/nsw_2015.R

base <- "https://raw.githubusercontent.com/michelleblom/margin-irv/master/"
dir <- tempfile("nsw")
dir.create(dir)
for (f in c("NSW2015.tar.gz", "NSW2015_results.tar.gz")) {
  utils::download.file(paste0(base, f), file.path(dir, f), mode = "wb", quiet = TRUE)
  utils::untar(file.path(dir, f), exdir = dir)
}

count_seat <- function(path) {
  x <- readLines(path, warn = FALSE)
  party <- trimws(strsplit(x[2], ",")[[1]])
  n <- length(party)
  m <- regmatches(x, regexec("^\\((.*)\\) : ([0-9]+)$", x))
  m <- m[lengths(m) == 3]
  prefs <- lapply(m, function(v) as.integer(strsplit(v[2], ",")[[1]]) + 1L)
  ballots <- as.numeric(vapply(m, `[`, "", 3))
  keep <- lengths(prefs) > 0
  prefs <- prefs[keep]
  ballots <- ballots[keep]
  tally <- function(alive) {
    top <- vapply(prefs, function(p) p[p %in% alive][1], 1L)
    out <- numeric(n)
    add <- tapply(ballots, top, sum)
    out[as.integer(names(add))] <- add
    out
  }
  candidate <- paste0(party, ave(seq_len(n), party, FUN = seq_along))
  alive <- seq_len(n)
  votes <- tally(alive)
  rows <- list(data.frame(count = 0L, candidate, party, votes, transfer = 0))
  k <- 0L
  while (length(alive) > 2) {
    k <- k + 1L
    low <- alive[which.min(votes[alive])]
    alive <- setdiff(alive, low)
    new <- tally(alive)
    i <- c(alive, low)
    rows[[k + 1L]] <- data.frame(count = k, candidate = candidate[i], party = party[i],
                                 votes = new[i], transfer = (new - votes)[i])
    votes <- new
  }
  do.call(rbind, rows)
}

files <- list.files(file.path(dir, "NSW2015"), "_ballots\\.txt$", full.names = TRUE)
seats <- sub("^Data_NA_(.*)\\.txt_ballots\\.txt$", "\\1", basename(files))
stopifnot(length(files) == 93)
counts <- do.call(rbind, lapply(seq_along(files), function(i) {
  cbind(division = gsub("_", " ", seats[i]), count_seat(files[i]))
}))
margin <- vapply(seats, function(s) {
  x <- readLines(file.path(dir, "NSW2015_results",
                           paste0("tgt_margin_Data_NA_", s, ".txt_ballots.txt")))
  as.numeric(sub("^Margin: *", "", grep("^Margin:", x, value = TRUE)))
}, 1)
answers <- data.frame(division = gsub("_", " ", seats), true_margin = unname(margin))

con <- gzfile("tests/testthat/fixtures/nsw-2015-counts.csv.gz", "wb")
utils::write.csv(counts, con, row.names = FALSE)
close(con)
utils::write.csv(answers, "tests/testthat/fixtures/nsw-2015-margins.csv", row.names = FALSE)
message(nrow(counts), " rows, ", nrow(answers), " seats")
