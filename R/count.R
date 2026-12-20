#' Replay a preferential count
#'
#' Runs a full preferential count from first preference votes, or from any
#' later stage of a count, passing each excluded candidate's ballots on with
#' a flow model from [sc_flows()]. The lowest candidate is excluded at each
#' count until `to` candidates remain.
#'
#' Use it to estimate counts the electoral commission never conducted: the
#' last three at a polling place, a seat on new boundaries, or a seat after a
#' swing in first preferences.
#'
#' Each seat is counted separately; if `x` has a `polling_place_id` column
#' (as from [sc_booth_votes()]), each polling place is.
#'
#' @param x A data frame with one row per candidate per seat and columns
#'   `division`, `candidate` and `votes`, plus `party` or `group`, and
#'   optionally `year` and `state`. If `x` holds several counts per seat (for
#'   example the output of [sc_stages()]), the replay starts from each seat's
#'   first count, using the candidates still in at that count.
#' @param flows An `sc_flows` object from [sc_flows()].
#' @param to Number of candidates left when the count stops. The default, 2,
#'   gives the two-candidate-preferred count.
#' @param exhaust Share of each bundle that exhausts instead of transferring,
#'   for optional preferential voting (as in New South Wales). A single
#'   number, or a vector named by group. Federal elections use full
#'   preferential voting, so the default is 0.
#' @param groups Party groups used when `x` has a `party` column but no
#'   `group` column. See [sc_party_groups()].
#'
#' @return A data frame of count stages in the format of [sc_stages()].
#'   Votes are fractional because transfers follow estimated proportions.
#'   `elected` marks the leader at the final count when `to` is 2.
#' @export
#' @examples
#' fl <- sc_flows(sc_stages(aec_dop[aec_dop$year == 2025, ]))
#' seat <- data.frame(
#'   division = "Example",
#'   candidate = c("Labor", "Liberal", "Greens", "One Nation", "Independent"),
#'   group = c("ALP", "LIB", "GRN", "ON", "IND"),
#'   votes = c(30, 32, 18, 12, 8)
#' )
#' res <- sc_count(seat, fl)
#' res[res$count == max(res$count), c("candidate", "share", "elected")]
sc_count <- function(x, flows, to = 2, exhaust = 0,
                     groups = sc_party_groups()) {
  check_flows(flows)
  if (!is.data.frame(x)) stop("`x` must be a data frame.", call. = FALSE)
  need <- c("division", "candidate", "votes")
  miss <- setdiff(need, names(x))
  if (length(miss)) {
    stop("`x` is missing column(s): ", paste(miss, collapse = ", "), ".",
         call. = FALSE)
  }
  if (!"group" %in% names(x)) {
    if (!"party" %in% names(x)) {
      stop("`x` needs a `party` or a `group` column.", call. = FALSE)
    }
    x$group <- sc_group(x$party, groups)
  }
  to <- as.integer(to)
  if (length(to) != 1 || is.na(to) || to < 1) {
    stop("`to` must be a single positive whole number.", call. = FALSE)
  }
  if (!is.numeric(exhaust) || !length(exhaust) || anyNA(exhaust) ||
      any(exhaust < 0 | exhaust > 1)) {
    stop("`exhaust` must be shares between 0 and 1.", call. = FALSE)
  }
  check_rows(x)
  if (!"year" %in% names(x)) x$year <- rep(NA_integer_, nrow(x))
  if (!"state" %in% names(x)) x$state <- rep(NA_character_, nrow(x))
  if (!"party" %in% names(x)) x$party <- rep(NA_character_, nrow(x))
  if (!"count" %in% names(x)) x$count <- rep(0L, nrow(x))

  key <- contest_key(x)
  start <- stats::ave(x$count, key, FUN = min)
  live <- x$count == start
  if ("excluded" %in% names(x)) live <- live & !x$excluded
  if ("remaining" %in% names(x)) live <- live & (x$votes > 0 | x$count == 0)
  x <- x[live, , drop = FALSE]
  if (!is.numeric(x$votes) || anyNA(x$votes) || any(x$votes < 0)) {
    stop("`votes` must be non-negative numbers with no missing values.",
         call. = FALSE)
  }

  key <- contest_key(x)
  pieces <- lapply(split(seq_len(nrow(x)), factor(key, unique(key))),
                   function(i) {
    s <- x[i, , drop = FALSE]
    res <- run_count(s$votes, s$group, flows, to, exhaust)
    stages_frame(s, res, to)
  })
  out <- bind_pieces(pieces)
  out <- out[order(out$year, out$division, booth_order(out), out$count,
                   -out$votes), ]
  rownames(out) <- NULL
  out
}

# Internal -------------------------------------------------------------------

run_count <- function(votes, groups, flows, to, exhaust = 0) {
  n <- length(votes)
  votes <- as.numeric(votes)
  alive <- rep(TRUE, n)
  vhist <- list(votes)
  thist <- list(rep(0, n))
  out_at <- rep(NA_integer_, n)
  k <- 0L
  while (sum(alive) > to) {
    k <- k + 1L
    cand <- which(alive)
    i <- cand[which.min(votes[cand])]
    rec <- setdiff(cand, i)
    p <- flow_weights(flows, groups[i], groups[rec])
    p <- p / sum(p)
    ex <- exhaust_rate(exhaust, groups[i])
    tr <- rep(0, n)
    tr[rec] <- votes[i] * (1 - ex) * p
    tr[i] <- -votes[i]
    votes <- votes + tr
    alive[i] <- FALSE
    out_at[i] <- k
    vhist[[k + 1L]] <- votes
    thist[[k + 1L]] <- tr
  }
  list(votes = do.call(cbind, vhist), transfer = do.call(cbind, thist),
       out_at = out_at)
}

exhaust_rate <- function(exhaust, group) {
  if (is.null(names(exhaust))) return(exhaust[1])
  e <- exhaust[group]
  if (is.na(e)) 0 else unname(e)
}

# The stages of one replayed count, as a list of columns.
stages_frame <- function(s, res, to) {
  n <- nrow(s)
  n_counts <- ncol(res$votes)
  base <- if ("count" %in% names(s)) min(s$count) else 0L
  out_at <- res$out_at
  k <- rep(seq_len(n_counts) - 1L, each = n)
  i <- rep(seq_len(n), times = n_counts)
  keep <- is.na(out_at[i]) | out_at[i] >= k
  i <- i[keep]
  k <- k[keep]
  v <- res$votes[cbind(i, k + 1L)]
  remaining <- vapply(seq_len(n_counts) - 1L,
                      function(j) sum(is.na(out_at) | out_at > j), 1L)
  out <- list(
    year = s$year[i], state = s$state[i], division = s$division[i]
  )
  if ("polling_place_id" %in% names(s)) {
    out$polling_place_id <- s$polling_place_id[i]
    out$polling_place <- if ("polling_place" %in% names(s)) {
      s$polling_place[i]
    } else {
      rep(NA_character_, length(i))
    }
  }
  out <- c(out, list(
    count = base + k, candidate = s$candidate[i], party = s$party[i],
    group = s$group[i], votes = v, transfer = res$transfer[cbind(i, k + 1L)],
    share = 100 * v / stats::ave(v, k, FUN = sum),
    remaining = remaining[k + 1L],
    excluded = !is.na(out_at[i]) & out_at[i] == k,
    elected = rep(NA, length(i))
  ))
  if (to <= 2) {
    last <- out$count == max(out$count) & !out$excluded
    win <- which(last)[which.max(out$votes[last])]
    out$elected <- out$candidate == out$candidate[win]
  }
  out
}

# Bind lists of equal-named columns into one data frame.
bind_pieces <- function(pieces) {
  cols <- names(pieces[[1]])
  out <- lapply(stats::setNames(cols, cols),
                function(cn) unlist(lapply(pieces, `[[`, cn), use.names = FALSE))
  as.data.frame(out, stringsAsFactors = FALSE)
}

check_rows <- function(x) {
  if (!nrow(x)) stop("`x` has no rows.", call. = FALSE)
  invisible(x)
}
