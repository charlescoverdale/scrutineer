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
#' Ties for last place follow section 274(9) of the Commonwealth Electoral
#' Act 1918: out goes the candidate who was behind at the last count at which
#' one of the tied candidates was behind the others. Where they have been
#' level throughout, the Act draws lots; `sc_count()` takes the one listed
#' first in `x`, so that the same data always give the same answer.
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
#'   for optional preferential voting (as at New South Wales elections). A
#'   single number, or a vector named by group. The default, `NULL`, takes the
#'   shares seen in the counts `flows` was fitted on, which are 0 for federal
#'   elections because they use full preferential voting.
#' @param groups Party groups used when `x` has a `party` column but no
#'   `group` column. See [sc_party_groups()].
#'
#' @return A data frame of count stages in the format of [sc_stages()].
#'   Votes are fractional because transfers follow estimated proportions.
#'   `elected` marks the leader at the final count when `to` is 2 or 1.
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
sc_count <- function(x, flows, to = 2, exhaust = NULL,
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
  to <- check_whole(to, "to", 1)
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

  x$group <- as.character(x$group)
  x$candidate <- as.character(x$candidate)
  key <- contest_key(x)
  check_candidates(x, key)
  check_known(flows, x$group)
  exhaust <- exhaust_rates(exhaust, flows)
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

# `exhaust` is a vector of rates named by group, from exhaust_rates().
run_count <- function(votes, groups, flows, to, exhaust) {
  n <- length(votes)
  votes <- as.numeric(votes)
  w <- seat_weights(flows, groups)
  ex <- unname(exhaust[groups])
  alive <- rep(TRUE, n)
  vhist <- list(votes)
  thist <- list(rep(0, n))
  out_at <- rep(NA_integer_, n)
  k <- 0L
  while (sum(alive) > to) {
    k <- k + 1L
    cand <- which(alive)
    i <- pick_lowest(vhist, cand)
    rec <- setdiff(cand, i)
    p <- w[i, rec] / sum(w[i, rec])
    tr <- rep(0, n)
    tr[rec] <- votes[i] * (1 - ex[i]) * p
    tr[i] <- -votes[i]
    votes <- votes + tr
    votes[i] <- 0
    alive[i] <- FALSE
    out_at[i] <- k
    vhist[[k + 1L]] <- votes
    thist[[k + 1L]] <- tr
  }
  list(votes = do.call(cbind, vhist), transfer = do.call(cbind, thist),
       out_at = out_at)
}

# The candidate to exclude. Ties go to whoever was behind at the last count
# at which one of them was behind the rest, then to the first listed.
pick_lowest <- function(vhist, cand) {
  lowest <- function(v) {
    low <- min(v[cand])
    cand[v[cand] <= low + 1e-9 * max(1, abs(low))]
  }
  tied <- lowest(vhist[[length(vhist)]])
  if (length(tied) == 1) return(tied)
  for (v in rev(vhist)) {
    low <- min(v[tied])
    behind <- tied[v[tied] <= low + 1e-9 * max(1, abs(low))]
    if (length(behind) == 1) return(behind)
  }
  tied[1]
}

# Exhaustion rates for every group the flows know, named by group.
exhaust_rates <- function(exhaust, flows) {
  groups <- rownames(flows$weights)
  rate <- function(x) stats::setNames(rep(x, length(groups)), groups)
  if (is.null(exhaust)) {
    return(if (is.null(flows$exhaust)) rate(0) else flows$exhaust[groups])
  }
  if (!is.numeric(exhaust) || !length(exhaust) || anyNA(exhaust) ||
      any(exhaust < 0 | exhaust > 1)) {
    stop("`exhaust` must be shares between 0 and 1.", call. = FALSE)
  }
  if (is.null(names(exhaust))) {
    if (length(exhaust) > 1) {
      stop("`exhaust` must be a single share or a vector named by group.",
           call. = FALSE)
    }
    return(rate(exhaust))
  }
  extra <- setdiff(names(exhaust), groups)
  if (length(extra)) {
    stop("`exhaust` names groups that `flows` does not have: ",
         paste(extra, collapse = ", "), ".", call. = FALSE)
  }
  out <- rate(0)
  out[names(exhaust)] <- exhaust
  out
}

check_whole <- function(x, name, least) {
  if (!is.numeric(x) || length(x) != 1 || is.na(x) || x < least ||
      x != floor(x)) {
    stop("`", name, "` must be a single whole number, ", least, " or more.",
         call. = FALSE)
  }
  as.integer(x)
}

check_candidates <- function(x, key) {
  dup <- duplicated(paste(key, x$candidate, sep = "\r"))
  if (any(dup)) {
    stop("A candidate appears more than once in the same count: ",
         x$candidate[dup][1], " (", x$division[dup][1], "). Use distinct names.",
         call. = FALSE)
  }
  invisible(x)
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
    out$elected <- i == i[last][which.max(out$votes[last])]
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
