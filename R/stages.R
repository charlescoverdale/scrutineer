#' Tidy a distribution of preferences
#'
#' Converts a distribution of preferences into one row per candidate per
#' count. Accepts the output of `readaec::get_dop()` as it comes, the
#' Australian Electoral Commission's own distribution of preferences file, the
#' bundled [aec_dop] data, or any data frame with the columns listed below,
#' such as a state electoral commission's results.
#'
#' Count 0 holds first preferences. At each later count one candidate is
#' excluded and their ballots are passed on. Rows for candidates excluded at
#' an earlier count are dropped, so each count holds the candidates still in
#' plus the one excluded at that count.
#'
#' If `x` has no `transfer` column, transfers are worked out from the change in
#' each candidate's votes from one count to the next, and a candidate who
#' drops out of `x` at a count is taken to be excluded at it.
#'
#' @param x A data frame. Either the output of `readaec::get_dop()`, or a
#'   data frame with columns `division`, `count` (0 for first preferences),
#'   `candidate` and `votes`, and optionally `year`, `state`, `party`,
#'   `group`, `transfer` and `elected`. Candidates in the same seat need
#'   distinct names.
#' @param groups Party groups used to fill the `group` column when `x` has
#'   none. See [sc_party_groups()].
#'
#' @return A data frame with one row per candidate per count and columns
#'   `year`, `state`, `division`, `count`, `candidate`, `party`, `group`,
#'   `votes`, `transfer`, `share` (percent of the votes in the count at that
#'   stage), `remaining` (candidates still in after the count), `excluded`
#'   (`TRUE` for the candidate excluded at that count) and `elected`.
#' @export
#' @examples
#' st <- sc_stages(aec_dop[aec_dop$year == 2025 & aec_dop$division == "Richmond", ])
#' st[st$count == max(st$count) - 1, c("candidate", "party", "share")]
sc_stages <- function(x, groups = sc_party_groups()) {
  if (!is.data.frame(x)) stop("`x` must be a data frame.", call. = FALSE)
  if ("calculationtype" %in% tolower(names(x))) x <- from_aec_dop(x)

  need <- c("division", "count", "candidate", "votes")
  miss <- setdiff(need, names(x))
  if (length(miss)) {
    stop("`x` is missing column(s): ", paste(miss, collapse = ", "), ".",
         call. = FALSE)
  }
  x <- as.data.frame(x, stringsAsFactors = FALSE)
  if (!"year" %in% names(x)) x$year <- rep(NA_integer_, nrow(x))
  if (!"state" %in% names(x)) x$state <- rep(NA_character_, nrow(x))
  if (!"party" %in% names(x)) x$party <- rep(NA_character_, nrow(x))
  if (!"elected" %in% names(x)) x$elected <- rep(NA, nrow(x))
  if (!"group" %in% names(x)) x$group <- sc_group(x$party, groups)
  for (v in c("division", "candidate", "party", "group")) {
    x[[v]] <- as.character(x[[v]])
  }

  if (!is.numeric(x$count) || anyNA(x$count) || any(x$count < 0) ||
      any(x$count != floor(x$count))) {
    stop("`count` must be whole numbers from 0.", call. = FALSE)
  }
  if (!is.numeric(x$votes) || anyNA(x$votes) || any(x$votes < 0)) {
    stop("`votes` must be non-negative numbers with no missing values.",
         call. = FALSE)
  }
  x$count <- as.integer(x$count)
  x$votes <- as.numeric(x$votes)
  check_candidates(x, paste(contest_key(x), x$count, sep = "\r"))
  if (!"transfer" %in% names(x)) x <- add_transfers(x)
  x$transfer[x$count == 0 & is.na(x$transfer)] <- 0
  x$excluded <- x$count > 0 & x$votes == 0 & !is.na(x$transfer) & x$transfer < 0
  keep <- x$count == 0 | x$votes > 0 | x$excluded
  x <- x[keep, , drop = FALSE]

  key <- contest_key(x)
  stage <- paste(key, x$count, sep = "\r")
  tot <- stats::ave(x$votes, stage, FUN = sum)
  x$share <- ifelse(tot > 0, 100 * x$votes / tot, NA_real_)
  x$remaining <- as.integer(stats::ave(
    as.numeric(x$count == 0 | x$votes > 0), stage, FUN = sum
  ))

  x <- x[order(x$year, x$division, x$count, -x$votes), , drop = FALSE]
  cols <- c("year", "state", "division", "count", "candidate", "party",
            "group", "votes", "transfer", "share", "remaining", "excluded",
            "elected")
  out <- x[, cols]
  rownames(out) <- NULL
  out
}

#' The n-candidate-preferred count
#'
#' Returns each seat's vote at the stage of the count when exactly `n`
#' candidates remain. `n = 2` is the two-candidate-preferred count the AEC
#' publishes. `n = 3` is the last three, the stage at which a three-way
#' contest is decided.
#'
#' @param x A data frame of count stages, from [sc_stages()] or [sc_count()].
#' @param n Number of remaining candidates. Seats that never had exactly `n`
#'   candidates in the count are dropped.
#'
#' @return The rows of `x` for the candidates still in at that stage, with a
#'   `rank` column (1 is the leader).
#' @export
#' @examples
#' st <- sc_stages(aec_dop[aec_dop$year == 2025, ])
#' last3 <- sc_ncp(st, 3)
#' head(last3[, c("division", "candidate", "party", "share", "rank")])
sc_ncp <- function(x, n = 3) {
  x <- as_stages(x)
  n <- check_whole(n, "n", 1)
  at <- x$remaining == n & (x$count == 0 | x$votes > 0) & !x$excluded
  key <- contest_key(x)
  first <- stats::ave(ifelse(at, x$count, Inf), key, FUN = min)
  out <- x[at & x$count == first, , drop = FALSE]
  okey <- contest_key(out)
  out$rank <- as.integer(stats::ave(-out$votes, okey,
                                    FUN = function(v) rank(v, ties.method = "first")))
  out <- out[order(out$year, out$division, booth_order(out), out$rank), ,
             drop = FALSE]
  rownames(out) <- NULL
  out
}

#' Preference transfers at each exclusion
#'
#' Turns count stages into one row per exclusion per recipient: the ballots
#' of the excluded candidate (the bundle) and how many went to each candidate
#' still in the count. These are the observations [sc_flows()] learns from.
#'
#' @param x A data frame of count stages, from [sc_stages()].
#'
#' @return A data frame with columns `year`, `division`, `count`, `from`,
#'   `from_party`, `from_group`, `to`, `to_party`, `to_group`, `votes` (ballots
#'   transferred), `bundle` (all ballots of the excluded candidate) and `share`
#'   (percent of the bundle). Ballots that exhausted under optional
#'   preferential voting are the gap between `bundle` and the sum of `votes`.
#' @export
#' @examples
#' tr <- sc_transfers(sc_stages(aec_dop[aec_dop$year == 2025, ]))
#' head(tr[tr$from_group == "GRN", c("division", "to", "to_group", "share")])
sc_transfers <- function(x) {
  x <- as_stages(x)
  x$stage <- paste(contest_key(x), x$count, sep = "\r")
  from <- x[x$excluded, c("stage", "year", "division", "count", "candidate",
                          "party", "group", "transfer")]
  names(from)[5:8] <- c("from", "from_party", "from_group", "bundle")
  from$bundle <- -from$bundle
  to <- x[x$count > 0 & !x$excluded, c("stage", "candidate", "party", "group",
                                       "transfer")]
  names(to)[2:5] <- c("to", "to_party", "to_group", "votes")
  out <- merge(from, to, by = "stage", sort = FALSE)
  out$share <- ifelse(out$bundle > 0, 100 * out$votes / out$bundle, NA_real_)
  out <- out[order(out$year, out$division, out$count, -out$votes),
             c("year", "division", "count", "from", "from_party",
               "from_group", "to", "to_party", "to_group", "votes",
               "bundle", "share")]
  rownames(out) <- NULL
  out
}

# Internal -------------------------------------------------------------------

from_aec_dop <- function(x) {
  names(x) <- tolower(names(x))
  if (!"division" %in% names(x) && "divisionnm" %in% names(x)) {
    x$division <- x$divisionnm
  }
  if (!"state" %in% names(x) && "stateab" %in% names(x)) x$state <- x$stateab
  if (!"party" %in% names(x) && "partyab" %in% names(x)) x$party <- x$partyab
  if (!"given_name" %in% names(x) && "givennm" %in% names(x)) {
    x$given_name <- x$givennm
  }
  if (!"year" %in% names(x)) x$year <- rep(NA_integer_, nrow(x))
  need <- c("division", "countnumber", "given_name", "surname", "party",
            "calculationtype", "calculationvalue", "ballotposition", "elected")
  miss <- setdiff(need, names(x))
  if (length(miss)) {
    stop("`x` looks like an AEC distribution of preferences but is missing ",
         "column(s): ", paste(miss, collapse = ", "), ".", call. = FALSE)
  }
  if (!"state" %in% names(x)) x$state <- rep(NA_character_, nrow(x))
  for (v in c("countnumber", "ballotposition", "calculationvalue")) {
    x[[v]] <- aec_number(x[[v]], v)
  }
  x$candidate <- full_name(x$given_name, x$surname)
  x$count <- x$countnumber

  pc <- x[x$calculationtype == "Preference Count", ]
  tc <- x[x$calculationtype == "Transfer Count",
          c("year", "division", "count", "candidate", "calculationvalue")]
  names(tc)[5] <- "transfer"
  pc$votes <- pc$calculationvalue
  out <- merge(
    pc[, c("year", "state", "division", "count", "ballotposition",
           "candidate", "party", "votes", "elected")],
    tc, by = c("year", "division", "count", "candidate"), all.x = TRUE
  )
  out$elected <- out$elected %in% c("Y", "#", TRUE)
  out
}

# The AEC's files are often read as text, to keep codes and names as printed.
aec_number <- function(x, name) {
  if (is.numeric(x)) return(x)
  out <- suppressWarnings(as.numeric(as.character(x)))
  if (anyNA(out)) {
    stop("Column `", name, "` holds something other than numbers: ",
         as.character(x)[is.na(out)][1], ".", call. = FALSE)
  }
  out
}

# Some candidates have a single name, which the AEC files as a surname with an
# empty given name.
full_name <- function(given, surname) {
  given[is.na(given)] <- ""
  surname[is.na(surname)] <- ""
  trimws(paste(trimws(given), trimws(surname)))
}

# Transfers from the change in votes between counts. A candidate missing from
# a count, after being in the one before, gets a row there with no votes.
add_transfers <- function(x) {
  if (!nrow(x)) {
    x$transfer <- numeric()
    return(x)
  }
  key <- contest_key(x)
  pieces <- lapply(split(x, factor(key, unique(key))), function(s) {
    counts <- sort(unique(s$count))
    s$transfer <- ifelse(s$count == counts[1], 0, NA_real_)
    for (k in seq_along(counts)[-1]) {
      was <- s[s$count == counts[k - 1], , drop = FALSE]
      now <- s$count == counts[k]
      before <- was$votes[match(s$candidate[now], was$candidate)]
      before[is.na(before)] <- 0
      s$transfer[now] <- s$votes[now] - before
      gone <- was[was$votes > 0 & !was$candidate %in% s$candidate[now], ,
                  drop = FALSE]
      if (nrow(gone)) {
        gone$count <- counts[k]
        gone$transfer <- -gone$votes
        gone$votes <- 0
        s <- rbind(s, gone)
      }
    }
    s
  })
  do.call(rbind, pieces)
}

as_stages <- function(x) {
  need <- c("division", "count", "candidate", "votes", "group", "remaining",
            "excluded")
  if (!is.data.frame(x) || !all(need %in% names(x))) {
    x <- sc_stages(x)
  }
  if (!"year" %in% names(x)) x$year <- rep(NA_integer_, nrow(x))
  x
}

# One contest per election and division, or per polling place when `x`
# holds polling places (as from sc_booth_votes()).
contest_key <- function(x) {
  yr <- if ("year" %in% names(x)) x$year else NA
  key <- paste(yr, x$division, sep = "\r")
  if ("polling_place_id" %in% names(x)) {
    key <- paste(key, x$polling_place_id, sep = "\r")
  }
  key
}

booth_order <- function(x) {
  if ("polling_place_id" %in% names(x)) x$polling_place_id else rep(0L, nrow(x))
}
