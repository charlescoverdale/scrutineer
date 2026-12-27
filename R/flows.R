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
#' Set `boot` to also refit the model on `boot` resamples of the seats
#' (drawn with replacement, keeping each seat's exclusions together). The
#' refits travel with the flows, and [sc_margins()] uses them to say how sure
#' each effective margin is. Call [base::set.seed()] first for reproducible
#' resamples.
#'
#' No seat follows the average exactly: how-to-vote cards, local candidates
#' and local history all move preferences. `spread` measures how far. It is
#' the standard deviation, across seats, of the log weight of a receiving
#' candidate around the fitted one, after taking out the noise of counting a
#' finite number of ballots, with large bundles counting for more. A value of
#' 0.25 means the odds of a ballot going to one candidate over another
#' typically sit within a factor of about 1.4 of the fitted odds.
#'
#' @param x A data frame of transfers from [sc_transfers()], or count stages
#'   from [sc_stages()].
#' @param prior Number of pseudo-ballots that shrink each group's weights
#'   towards the pooled fit. Larger values mean more shrinkage.
#' @param boot Number of resampled refits to keep, 0 (the default) for none.
#' @param tol,max_iter Convergence tolerance and iteration limit. A fit that
#'   reaches the limit gives a warning.
#'
#' @return An object of class `sc_flows`: a list with `weights` (a matrix,
#'   rows are the excluded group and columns the receiving group, rows sum to
#'   one), `pooled` (the pooled weights), `exclusions` and `ballots` (the
#'   number of exclusions and ballots behind each row), `exhaust` (the share
#'   of each group's bundles that went to nobody, 0 under full preferential
#'   voting), `spread` (see Details), `prior` and, when `boot` is above 0,
#'   `draws` (a list of `sc_flows` refits).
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
  if (!is.data.frame(x)) stop("`x` must be a data frame.", call. = FALSE)
  if (!all(c("from_group", "to_group", "votes") %in% names(x))) {
    x <- sc_transfers(x)
  }
  check_number(prior, "prior")
  check_number(boot, "boot")
  x <- x[!is.na(x$votes) & !is.na(x$from_group) & !is.na(x$to_group), ,
         drop = FALSE]
  if (!nrow(x)) stop("No transfers to learn from.", call. = FALSE)
  if (any(x$votes < 0)) {
    stop("`votes` transferred cannot be negative.", call. = FALSE)
  }
  x$from_group <- as.character(x$from_group)
  x$to_group <- as.character(x$to_group)

  groups <- sort(unique(c(x$from_group, x$to_group)))
  out <- fit_flows(x, groups, prior, tol, max_iter)
  if (!out$converged) {
    warning("The fit had not settled after ", max_iter, " iterations. Raise ",
            "`max_iter`, or raise `prior` if some groups rarely meet.",
            call. = FALSE)
  }
  out$converged <- NULL
  if (boot >= 1) {
    out$draws <- flows_boot(x, floor(boot), groups, prior, tol, max_iter,
                            out$pooled)
  }
  out
}

# One fit. `absent` gives the pooled weights to use for groups that a
# resample happens to leave out, so every refit covers the same groups.
fit_flows <- function(x, groups, prior, tol, max_iter, absent = NULL) {
  obs <- paste(x$year, x$division, x$count, sep = "\r")
  ids <- unique(obs)
  oi <- match(obs, ids)
  gi <- match(x$to_group, groups)
  n_obs <- length(ids)
  n_grp <- length(groups)

  # cmat: ballots each group received; mmat: its candidates in the count
  cell <- (gi - 1) * n_obs + oi
  cmat <- mmat <- matrix(0, n_obs, n_grp)
  add <- rowsum(cbind(x$votes, 1), cell)
  at <- as.integer(rownames(add))
  cmat[at] <- add[, 1]
  mmat[at] <- add[, 2]
  holder <- x$from_group[match(ids, obs)]

  fit <- luce_mm(cmat, mmat, rep(0, n_grp), 0, tol, max_iter)
  ok <- fit$converged
  pooled <- fit$w
  gone <- colSums(mmat) == 0
  if (any(gone) && !is.null(absent)) {
    pooled <- pooled * sum(absent[!gone])
    pooled[gone] <- absent[gone]
  }
  pooled <- pmax(pooled, 1e-6)
  pooled <- pooled / sum(pooled)

  w <- matrix(NA_real_, n_grp, n_grp, dimnames = list(from = groups, to = groups))
  excl <- stats::setNames(integer(n_grp), groups)
  ballots <- exhaust <- stats::setNames(numeric(n_grp), groups)
  bundle <- if ("bundle" %in% names(x)) x$bundle[match(ids, obs)] else rowSums(cmat)
  for (g in groups) {
    rows <- holder == g
    excl[g] <- sum(rows)
    ballots[g] <- sum(cmat[rows, ])
    if (any(rows) && sum(bundle[rows]) > 0) {
      exhaust[g] <- min(1, max(0, 1 - ballots[g] / sum(bundle[rows])))
    }
    if (any(rows)) {
      fit <- luce_mm(cmat[rows, , drop = FALSE], mmat[rows, , drop = FALSE],
                     prior * pooled, prior, tol, max_iter)
      ok <- ok && fit$converged
      w[g, ] <- fit$w
    } else {
      w[g, ] <- pooled
    }
  }

  structure(
    list(weights = w, pooled = stats::setNames(pooled, groups),
         exclusions = excl, ballots = ballots, exhaust = exhaust,
         spread = flow_spread(x, obs, w), prior = prior, converged = ok),
    class = "sc_flows"
  )
}

# How far each seat's transfers sit from the fitted weights, by group. For an
# exclusion with n receivers, the log ratios of votes to weights, centred,
# have expected sum of squares (n - 1) * (spread^2 + mean(1 / votes)).
# Exclusions are weighted by bundle size, and groups with few exclusions are
# shrunk towards all groups together.
flow_spread <- function(x, obs, w, shrink = 10) {
  x$obs <- obs
  x <- x[x$votes > 0, , drop = FALSE]
  e <- log(x$votes) - log(pmax(w[cbind(x$from_group, x$to_group)], 1e-9))
  obs <- factor(x$obs, unique(x$obs))
  e <- e - stats::ave(e, obs)
  n <- as.vector(table(obs))
  ss <- as.vector(rowsum(e^2, obs)) - (n - 1) * as.vector(rowsum(1 / x$votes, obs)) / n
  size <- as.vector(rowsum(x$votes, obs))
  g <- factor(x$from_group[!duplicated(obs)], rownames(w))
  use <- n > 1
  if (!any(use)) return(stats::setNames(rep(0, nrow(w)), rownames(w)))
  moment <- function(i) max(0, sum(size[i] * ss[i]) / sum(size[i] * (n[i] - 1)))
  all <- moment(which(use))
  out <- vapply(rownames(w), function(h) {
    i <- which(use & g == h)
    if (!length(i)) return(all)
    (shrink * all + length(i) * moment(i)) / (shrink + length(i))
  }, 1)
  sqrt(out)
}

# Refit on resamples of seats. A seat drawn twice enters as two seats.
flows_boot <- function(x, boot, groups, prior, tol, max_iter, pooled) {
  key <- paste(x$year, x$division, sep = "\r")
  seats <- unique(key)
  rows <- split(seq_len(nrow(x)), factor(key, seats))
  lapply(seq_len(boot), function(b) {
    pick <- sample.int(length(seats), length(seats), replace = TRUE)
    xb <- x[unlist(rows[pick], use.names = FALSE), , drop = FALSE]
    xb$division <- paste(xb$division, rep(seq_along(pick), lengths(rows[pick])),
                         sep = "\r")
    fit <- fit_flows(xb, groups, prior, tol, max_iter, absent = pooled)
    fit$converged <- NULL
    fit
  })
}

#' How an excluded candidate's ballots split
#'
#' @param flows An `sc_flows` object from [sc_flows()].
#' @param from Group of the excluded candidate. It must be one the flows
#'   know, as must every group in `to`.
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
  if (!is.character(from) || length(from) != 1 || is.na(from)) {
    stop("`from` must be a single group.", call. = FALSE)
  }
  if (!length(to)) stop("`to` must name at least one group.", call. = FALSE)
  check_known(flows, c(from, to))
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
#'   A pair not given gets a weight of zero; a group given no weights at all
#'   splits in proportion to the column totals. Zero means the group gets
#'   nothing while anyone else is left to take the ballots.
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
    weights$from <- as.character(weights$from)
    weights$to <- as.character(weights$to)
    if (anyNA(weights$from) || anyNA(weights$to)) {
      stop("`from` and `to` cannot be missing.", call. = FALSE)
    }
    if (anyDuplicated(weights[c("from", "to")])) {
      stop("`weights` gives the same `from` and `to` pair more than once.",
           call. = FALSE)
    }
    if (!is.numeric(weights$weight)) {
      stop("`weight` must be numeric.", call. = FALSE)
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
  if (anyDuplicated(rownames(weights)) || anyDuplicated(colnames(weights))) {
    stop("`weights` names a group more than once.", call. = FALSE)
  }
  if (any(!is.finite(weights))) {
    stop("`weights` cannot be missing or infinite. Use 0 for a pair with no ",
         "flow.", call. = FALSE)
  }
  if (any(weights < 0)) stop("`weights` cannot be negative.", call. = FALSE)
  groups <- union(rownames(weights), colnames(weights))
  w <- matrix(0, length(groups), length(groups),
              dimnames = list(from = groups, to = groups))
  w[rownames(weights), colnames(weights)] <- weights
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
         exhaust = stats::setNames(numeric(length(groups)), groups),
         spread = stats::setNames(numeric(length(groups)), groups),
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
  if (any(x$exhaust > 0.0005)) {
    cat("\nShare of each group's ballots that exhausted (percent):\n")
    print(round(100 * x$exhaust, digits))
  }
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
  converged <- FALSE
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
      converged <- TRUE
      break
    }
    w <- w_new
  }
  list(w = w, converged = converged)
}

# Weights of a bundle from `from` over candidates of groups `to`. A tiny
# floor lets a bundle go somewhere when every weight left is zero.
flow_weights <- function(flows, from, to) {
  pmax(unname(flows$weights[from, to]), 1e-9)
}

# The same for every pair of candidates in a seat: rows excluded, columns
# receiving.
seat_weights <- function(flows, groups) {
  matrix(pmax(flows$weights[groups, groups], 1e-9), length(groups))
}

check_known <- function(flows, groups) {
  miss <- setdiff(unique(groups), rownames(flows$weights))
  if (length(miss)) {
    stop("`flows` has no preferences to or from ",
         if (length(miss) == 1) "group " else "groups ",
         paste(miss, collapse = ", "), ". It covers ",
         paste(rownames(flows$weights), collapse = ", "),
         ". Fit it on counts with the same groups, or change the groups.",
         call. = FALSE)
  }
  invisible(flows)
}

check_number <- function(x, name) {
  if (!is.numeric(x) || length(x) != 1 || is.na(x) || x < 0) {
    stop("`", name, "` must be a single non-negative number.", call. = FALSE)
  }
  invisible(x)
}

check_flows <- function(flows) {
  if (!inherits(flows, "sc_flows")) {
    stop("`flows` must be an `sc_flows` object from sc_flows().", call. = FALSE)
  }
  invisible(flows)
}
