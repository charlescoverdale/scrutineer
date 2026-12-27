# Cut real AEC files down to a few rows for the tests, so that the readers are
# tested on the layouts the AEC publishes.
# Run from the package root: Rscript data-raw/test_fixtures.R
#
# The rows are the AEC's, licensed under CC BY 4.0.

devtools::load_all()
dir <- "tests/testthat/fixtures"
dir.create(dir, showWarnings = FALSE)
get_file <- function(event, file) {
  cache_download(sprintf("%s/%d/Website/Downloads/%s", aec_url(), event, file), file)
}
# Keep the lines whose fields match, with everything above the first row.
cut_file <- function(path, out, head, keep) {
  x <- readLines(path, encoding = "UTF-8", warn = FALSE)
  body <- x[-seq_len(head)]
  writeLines(c(x[seq_len(head)], body[keep(body)]), file.path(dir, out), useBytes = TRUE)
}

# Distribution of preferences: La Trobe 2022, with a candidate who has one name.
cut_file(get_file(27966L, "HouseDopByDivisionDownload-27966.csv"), "dop-2022.csv", 2,
         function(b) grepl(",La Trobe,", b))
# Votes by polling place: three places in Newcastle 2025, where the AEC gives an
# unaffiliated candidate the code NAFD, and one place with no votes.
nsw <- "HouseStateFirstPrefsByPollingPlaceDownload-31496-NSW.csv"
f <- read_aec(get_file(31496L, nsw))
f <- f[f$DivisionNm == "Newcastle", ]
tot <- tapply(as.numeric(f$OrdinaryVotes), f$PollingPlaceID, sum)
pick <- c(names(sort(tot[tot > 0], decreasing = TRUE))[c(1, 10)],
          names(tot)[tot > 0 & !grepl("PPVC", f$PollingPlace[match(names(tot), f$PollingPlaceID)])][3])
cut_file(get_file(31496L, nsw), "first-2025-nsw.csv", 2, function(b) {
  grepl(paste0(",Newcastle,(", paste(pick, collapse = "|"), "),"), b)
})
cut_file(get_file(31496L, "HouseTcpByCandidateByPollingPlaceDownload-31496.csv"),
         "tcp-2025.csv", 2, function(b) {
  grepl(paste0(",Newcastle,(", paste(pick, collapse = "|"), "),"), b)
})
# Votes by SA1, 2019, 2022 and 2025: the first two SA1s of Bass.
sa1 <- c("2019" = "polling-place-by-sa1s-2019.csv",
         "2022" = "2022-federal-election-votes-sa1.csv",
         "2025" = "2025-federal-election-votes-sa1-nat.zip")
for (y in names(sa1)) {
  invisible(sc_sa1_votes(as.integer(y)))
  path <- file.path(cache_dir(), sa1[[y]])
  if (grepl("zip$", path)) {
    path <- utils::unzip(path, exdir = tempfile("sa1"))
  }
  head <- readLines(path, n = 1, encoding = "UTF-8")
  cut_file(path, paste0("sa1-", y, ".csv"), 1, function(b) {
    i <- grep("Bass", b)
    id <- vapply(strsplit(gsub('"', "", b[i]), ","), `[`, "", 4)
    seq_along(b) %in% i[id %in% unique(id)[1:2]]
  })
}
print(file.info(list.files(dir, full.names = TRUE))["size"])
