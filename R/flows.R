#' Estimate preference flows from distributions of preferences
#'
#' Fits a model of where an excluded candidate's ballots go, using every
#' exclusion in one or more distributions of preferences.
#'
#' Each party group `h` has a weight `w[h, r]` for every group `r`. When a
#' candidate from group `h` is excluded, their bundle splits among the
#' candidates still in the count in proportion to those candidates' weights.
#' This is a Luce choice model: the split between any two candidates does not
#' depend on who else is still in the count. It is fitted by maximum
#' likelihood, treating each transferred ballot as one observation, with the
#' minorisation-maximisation algorithm of Hunter (2004).
#'
#' Weights for each group are shrunk towards a pooled fit across all groups,
#' by adding `prior` pseudo-ballots that split in the pooled proportions.
#' This keeps the weights finite for pairings the data never saw, such as a
#' Labor bundle splitting between a Liberal and a National.
#'
#' The model follows the bundle, not the ballots inside it: a Greens bundle
#' late in the count includes ballots that reached the Greens from earlier
#' exclusions, and the model treats them as Greens ballots. The AEC does not
#' publish ballot-level preferences for the House, so the bundle is the
#' finest unit available.
#'
#' @param x A data frame of transfers from [sc_transfers()], or count stages
#'   from [sc_stages()].
#' Set `boot` to also refit the model on `boot` resamples of the seats
#' (drawn with replacement, keeping each seat's exclusions together). The
#' refits travel with the flows: [sc_margins()] uses them to say how sure
#' each effective margin is. Call [base::set.seed()] first for reproducible
#' resamples.
#'
#' @param prior Number of pseudo-ballots that shrink each group's weights
#'   towards the pooled fit. Larger values mean more shrinkage.
#' @param boot Number of resampled refits to keep, 0 (the default) for none.
#' @param tol,max_iter Convergence tolerance and iteration limit.
#'
#' @return An object of class `sc_flows`: a list with `weights` (a matrix,
#'   rows are the excluded group and columns the receiving group, rows sum to
#'   one), `pooled` (the pooled weights), `exclusions` and `ballots` (the
#'   number of exclusions and ballots behind each row), `prior` and, when
#'   `boot` is above 0, `draws` (a list of `sc_flows` refits).
#'
#' @references Hunter, D. R. (2004). MM algorithms for generalized
#'   Bradley-Terry models. *The Annals of Statistics*, 32(1), 384-406.
#'   \doi{10.1214/aos/1079120141}
#' @seealso [sc_split()] to read flows for a given set of candidates,
#'   [sc_count()] to replay a count with them.
#' @export
#' @examples
#' fl <- sc_flows(sc_stages(aec_dop[aec_dop$year == 2025, ]))
#' fl
#' # A Labor bundle with Greens and Liberal candidates still in the count
#' sc_split(fl, "ALP", c("GRN", "LIB"))
sc_flows <- function(x, prior = 5000, boot = 0, tol = 1e-10,
                     max_iter = 10000) {
  if (!all(c("from_group", "to_group", "votes") %in% names(x))) {
    x <- sc_transfers(x)
  }
  x <- x[!is.na(x$votes) & !is.na(x$from_group) & !is.na(x$to_group), ]
  if (!nrow(x)) stop("No transfers to learn from.", call. = FALSE)
  if (!is.numeric(prior) || length(prior) != 1 || prior < 0) {
    stop("`prior` must be a single non-negative number.", call. = FALSE)
  }
  if (!is.numeric(boot) || length(boot) != 1 || is.na(boot) || boot < 0) {
    stop("`boot` must be a single non-negative whole number.", call. = FALSE)
  }

  groups <- sort(unique(c(x$from_group, x$to_group)))
  obs <- paste(x$year, x$division, x$count, sep = "\r")
  ids <- unique(obs)
  oi <- match(obs, ids)
  gi <- match(x$to_group, groups)
  n_obs <- length(ids)
  n_grp <- length(groups)

  # c: ballots each group received; m: candidates of each group in the count
  cmat <- matrix(0, n_obs, n_grp)
  mmat <- matrix(0, n_obs, n_grp)
  idx <- cbind(oi, gi)
  for (k in seq_len(nrow(idx))) {
    cmat[idx[k, 1], idx[k, 2]] <- cmat[idx[k, 1], idx[k, 2]] + max(x$votes[k], 0)
    mmat[idx[k, 1], idx[k, 2]] <- mmat[idx[k, 1], idx[k, 2]] + 1
  }
  holder <- x$from_group[match(ids, obs)]

  pooled <- luce_mm(cmat, mmat, rep(0, n_grp), 0, tol, max_iter)
  pooled <- pmax(pooled, 1e-6)
  pooled <- pooled / sum(pooled)

  w <- matrix(NA_real_, n_grp, n_grp, dimnames = list(from = groups, to = groups))
  excl <- stats::setNames(integer(n_grp), groups)
  ballots <- stats::setNames(numeric(n_grp), groups)
  for (g in groups) {
    rows <- holder == g
    excl[g] <- sum(rows)
    ballots[g] <- sum(cmat[rows, ])
    w[g, ] <- if (any(rows)) {
      luce_mm(cmat[rows, , drop = FALSE], mmat[rows, , drop = FALSE],
              prior * pooled, prior, tol, max_iter)
    } else {
      pooled
    }
  }

  out <- structure(
    list(weights = w, pooled = stats::setNames(pooled, groups),
         exclusions = excl, ballots = ballots, prior = prior),
    class = "sc_flows"
  )
  if (boot >= 1) out$draws <- flows_boot(x, floor(boot), prior, tol, max_iter)
  out
}

# Refit on resamples of seats. A seat drawn twice enters as two seats.
flows_boot <- function(x, boot, prior, tol, max_iter) {
  key <- paste(x$year, x$division, sep = "\r")
  seats <- unique(key)
  rows <- split(seq_len(nrow(x)), factor(key, seats))
  lapply(seq_len(boot), function(b) {
    pick <- sample.int(length(seats), length(seats), replace = TRUE)
    i <- unlist(rows[pick], use.names = FALSE)
    xb <- x[i, , drop = FALSE]
    xb$division <- paste(xb$division, rep(seq_along(pick), lengths(rows[pick])),
                         sep = "\r")
    sc_flows(xb, prior = prior, tol = tol, max_iter = max_iter)
  })
}

#' How an excluded candidate's ballots split
#'
#' @param flows An `sc_flows` object from [sc_flows()].
#' @param from Group of the excluded candidate.
#' @param to Groups of the candidates still in the count, one entry per
#'   candidate (repeat a group if two of its candidates remain).
#'
#' @return A numeric vector of shares summing to one, named by `to`.
#' @export
#' @examples
#' fl <- sc_flows(sc_stages(aec_dop[aec_dop$year == 2025, ]))
#' sc_split(fl, "GRN", c("ALP", "LIB"))
#' sc_split(fl, "ON", c("ALP", "LIB", "IND"))
sc_split <- function(flows, from, to) {
  check_flows(flows)
  w <- flow_weights(flows, from, to)
  stats::setNames(w / sum(w), to)
}

#' Build a flow model from your own assumptions
#'
#' Turns a matrix of weights into an `sc_flows` object, so a count can be
#' replayed under assumed preference flows instead of estimated ones, for
#' example "Greens preferences split 80:20 to Labor".
#'
#' @param weights Either a data frame with columns `from`, `to` and
#'   `weight`, or a numeric matrix with row and column names (rows are the
#'   group of the excluded candidate, columns the receiving group). Weights
#'   are relative: each `from` group's weights are rescaled to sum to one.
#'   Pairs not given get a weight of zero; a group given no weights at all
#'   splits in proportion to the column totals.
#'
#' @return An object of class `sc_flows`.
#' @export
#' @examples
#' fl <- sc_as_flows(data.frame(
#'   from   = c("GRN", "GRN", "ALP", "ALP", "LIB", "LIB"),
#'   to     = c("ALP", "LIB", "GRN", "LIB", "ALP", "GRN"),
#'   weight = c(80,    20,    85,    15,    70,    30)
#' ))
#' sc_split(fl, "GRN", c("ALP", "LIB"))
sc_as_flows <- function(weights) {
  if (is.data.frame(weights)) {
    if (!all(c("from", "to", "weight") %in% names(weights))) {
      stop("A data frame of weights needs columns `from`, `to` and `weight`.",
           call. = FALSE)
    }
    g <- union(weights$from, weights$to)
    m <- matrix(0, length(g), length(g), dimnames = list(g, g))
    m[cbind(match(weights$from, g), match(weights$to, g))] <- weights$weight
    weights <- m
  }
  if (!is.matrix(weights) || !is.numeric(weights) ||
      is.null(rownames(weights)) || is.null(colnames(weights))) {
    stop("`weights` must be a numeric matrix with row and column names.",
         call. = FALSE)
  }
  if (any(weights < 0, na.rm = TRUE)) {
    stop("`weights` cannot be negative.", call. = FALSE)
  }
  groups <- union(rownames(weights), colnames(weights))
  w <- matrix(0, length(groups), length(groups),
              dimnames = list(from = groups, to = groups))
  w[rownames(weights), colnames(weights)] <- weights
  w[is.na(w)] <- 0
  pooled <- colSums(w)
  pooled <- if (sum(pooled) > 0) pooled / sum(pooled) else pooled + 1 / length(pooled)
  for (g in groups) {
    if (sum(w[g, ]) == 0) w[g, ] <- pooled
    w[g, ] <- w[g, ] / sum(w[g, ])
  }
  structure(
    list(weights = w, pooled = pooled,
         exclusions = stats::setNames(integer(length(groups)), groups),
         ballots = stats::setNames(numeric(length(groups)), groups),
         prior = NA_real_),
    class = "sc_flows"
  )
}

#' @export
print.sc_flows <- function(x, digits = 0, ...) {
  w <- x$weights
  src <- if (is.na(x$prior)) "user-supplied" else
    paste(sum(x$exclusions), "exclusions")
  cat("<sc_flows> Luce preference flows,", nrow(w), "groups,", src,
      if (length(x$draws)) paste0("(", length(x$draws), " resampled refits)"),
      "\n")
  cat("Rows: group excluded. Columns: relative weight of each receiving group\n")
  cat("(percent; a bundle splits in proportion to the weights of the\n",
      "candidates still in the count).\n\n", sep = "")
  print(round(100 * w, digits))
  invisible(x)
}

# Internal -------------------------------------------------------------------

# Minorisation-maximisation for Luce weights with count data (Hunter 2004).
# cmat[o, r]: ballots group r received in observation o.
# mmat[o, r]: number of group-r candidates in the count in observation o.
# a, b: pseudo-observation in which every group stands once, b ballots split
# as a.
luce_mm <- function(cmat, mmat, a, b, tol, max_iter) {
  n_grp <- ncol(cmat)
  tot <- rowSums(cmat)
  num <- colSums(cmat) + a
  seen <- colSums(mmat) > 0 | a > 0
  w <- ifelse(seen, 1 / n_grp, 0)
  for (it in seq_len(max_iter)) {
    denom <- as.vector(mmat %*% w)
    ok <- denom > 0
    den <- colSums(mmat[ok, , drop = FALSE] * (tot[ok] / denom[ok])) +
      b / sum(w)
    w_new <- ifelse(den > 0, num / den, 0)
    w_new <- w_new / sum(w_new)
    if (max(abs(w_new - w)) < tol) {
      w <- w_new
      break
    }
    w <- w_new
  }
  w
}

flow_weights <- function(flows, from, to) {
  w <- flows$weights
  pooled <- flows$pooled
  row <- if (from %in% rownames(w)) w[from, ] else pooled
  out <- row[match(to, names(row))]
  # A receiving group the flows never saw gets the smallest known weight.
  out[is.na(out)] <- min(row[row > 0])
  out <- pmax(out, 1e-9)
  unname(out)
}

check_flows <- function(flows) {
  if (!inherits(flows, "sc_flows")) {
    stop("`flows` must be an `sc_flows` object from sc_flows().", call. = FALSE)
  }
  invisible(flows)
}
