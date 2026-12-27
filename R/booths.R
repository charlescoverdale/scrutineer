#' Votes at every polling place
#'
#' Downloads the AEC's House of Representatives results by polling place for
#' a federal election: first preferences for every candidate, or the
#' two-candidate-preferred count, at every polling place and pre-poll voting
#' centre. Declaration votes (postal, absent, provisional and declaration
#' pre-poll) are not counted by polling place and are not included.
#'
#' First preferences at a polling place are the start of a count. Pass them
#' to [sc_count()] with a flow model to estimate the counts the AEC never
#' conducts at polling places, such as the last three:
#' `sc_ncp(sc_count(sc_booth_votes(), flows, to = 3), 3)`. The AEC's own
#' two-candidate-preferred count by polling place (`type = "tcp"`) is the
#' check on such estimates.
#'
#' The AEC sometimes takes its results site offline and sends every visitor to
#' its home page, as it did in late December 2026. Files already in the cache
#' still work. For the rest, the Internet Archive holds copies as they stood
#' on the day they were saved. To read from there, set this and then set it
#' back to `NULL` when done:
#'
#' ```
#' options(scrutineer.aec_url = "https://web.archive.org/web/2026id_/https://results.aec.gov.au")
#' ```
#'
#' @param year Election year: 2016, 2019, 2022 or 2025.
#' @param type `"first"` for first preferences (eight files, one per state
#'   and territory, about 7 MB in all) or `"tcp"` for the
#'   two-candidate-preferred count (one file, about 2 MB).
#' @param refresh Download again even if the files are in the cache.
#'
#' @return A data frame with one row per candidate per polling place and
#'   columns `year`, `state`, `division`, `polling_place_id`, `polling_place`,
#'   `vote_type` (`"ordinary"` or `"pre-poll"` for pre-poll voting centres),
#'   `candidate` (given name and surname, as in [aec_dop]), `party` (AEC
#'   party code, `"IND"` for independents), `ballot_position` and `votes`
#'   (formal ordinary votes). Informal votes and polling places with no
#'   formal votes are dropped.
#' @source Australian Electoral Commission, <https://results.aec.gov.au>,
#'   licensed under CC BY 4.0.
#' @seealso [sc_count()] to count each polling place, [sc_notional()] to
#'   move the votes onto other boundaries.
#' @export
#' @examples
#' \donttest{
#' op <- options(scrutineer.cache_dir = file.path(tempdir(), "scrutineer"))
#' try({
#'   tcp <- sc_booth_votes(2025, type = "tcp")
#'   head(tcp[, c("division", "polling_place", "candidate", "votes")])
#' })
#' options(op)
#' }
sc_booth_votes <- function(year = 2025, type = c("first", "tcp"),
                           refresh = FALSE) {
  type <- match.arg(type)
  events <- c("2016" = 20499L, "2019" = 24310L, "2022" = 27966L,
              "2025" = 31496L)
  if (length(year) != 1 || !as.character(year) %in% names(events)) {
    stop("`year` must be one of ", paste(names(events), collapse = ", "), ".",
         call. = FALSE)
  }
  ev <- events[[as.character(year)]]
  base <- sprintf("%s/%d/Website/Downloads/", aec_url(), ev)
  files <- if (type == "first") {
    sprintf("HouseStateFirstPrefsByPollingPlaceDownload-%d-%s.csv", ev,
            c("NSW", "VIC", "QLD", "WA", "SA", "TAS", "ACT", "NT"))
  } else {
    sprintf("HouseTcpByCandidateByPollingPlaceDownload-%d.csv", ev)
  }
  raw <- lapply(files, function(f) {
    path <- cache_download(paste0(base, f), f, refresh)
    read_aec(path)
  })
  booth_votes_tidy(do.call(rbind, raw), year)
}

# Where the AEC's results files are read from.
aec_url <- function() {
  url <- getOption("scrutineer.aec_url", default = "https://results.aec.gov.au")
  if (!is.character(url) || length(url) != 1 || is.na(url) ||
      !grepl("^https?://", url)) {
    stop("Option `scrutineer.aec_url` must be one web address starting with ",
         "https://.", call. = FALSE)
  }
  sub("/+$", "", url)
}

# The AEC's results files carry a title line above the header. A candidate can
# be called NA, so nothing is read as missing.
read_aec <- function(path) {
  utils::read.csv(path, skip = 1, colClasses = "character", check.names = FALSE,
                  encoding = "UTF-8", na.strings = character())
}

booth_votes_tidy <- function(x, year) {
  need <- c("StateAb", "DivisionNm", "PollingPlaceID", "PollingPlace",
            "Surname", "GivenNm", "BallotPosition", "PartyAb", "OrdinaryVotes")
  miss <- setdiff(need, names(x))
  if (length(miss)) {
    stop("Unexpected AEC file layout; missing ", paste(miss, collapse = ", "),
         ".", call. = FALSE)
  }
  x <- x[x$Surname != "Informal", , drop = FALSE]
  party <- trimws(x$PartyAb)
  party[party == ""] <- NA
  name <- trimws(x$PollingPlace)
  out <- data.frame(
    year = as.integer(year),
    state = x$StateAb,
    division = x$DivisionNm,
    polling_place_id = as.integer(x$PollingPlaceID),
    polling_place = name,
    vote_type = ifelse(grepl("PPVC|PREPOLL|Pre-Poll", name, ignore.case = TRUE),
                       "pre-poll", "ordinary"),
    candidate = full_name(x$GivenNm, x$Surname),
    party = party,
    ballot_position = as.integer(x$BallotPosition),
    votes = as.numeric(x$OrdinaryVotes),
    stringsAsFactors = FALSE
  )
  key <- paste(out$division, out$polling_place_id, sep = "\r")
  tot <- stats::ave(out$votes, key, FUN = sum)
  out <- out[tot > 0, , drop = FALSE]
  out <- out[order(out$state, out$division, out$polling_place_id,
                   out$ballot_position), , drop = FALSE]
  rownames(out) <- NULL
  out
}
