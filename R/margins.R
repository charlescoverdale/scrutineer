#' How close each seat came to a different winner
#'
#' The published margin is the winner's two-candidate-preferred vote minus
#' 50: the share of the vote that would have to move from the winner to the
#' runner-up at the final count to change the result. In a three- or four-way
#' contest a smaller shift can be enough at an earlier count, by changing who
#' is excluded and so who makes the final two. `sc_margins()` looks for the
#' smallest one.
#'
#' At each count with three to `max_remaining` candidates left, votes may move
#' from any of them to any other. `sc_margins()` finds the smallest number that
#' has to move for someone else to be excluded and, in the end, someone else to
#' win. It checks every order in which the remaining candidates could go out,
#' with `flows` deciding where their ballots go; for a given order the cheapest
#' shift is a small linear programme, and orders that cannot beat the best
#' shift so far are skipped. This is the branch-and-bound search of Magrino and
#' others (2011) and Blom and others (2016), with estimated flows in place of
#' the ballots, which the Australian Electoral Commission does not publish for
#' the House of Representatives.
#'
#' Two things keep the answer close to what happened. The votes at the count
#' where the shift is made are the real ones, so the flow model is used only
#' from there on. And orders of exclusion that come back to a set of candidates
#' the real count also reached are left out. Under full preferential voting the
#' tallies depend only on who is left, not on the order the others went out, so
#' a shift that leads back to the real last three, say, can never be smaller
#' than the smallest one at the last three itself. In particular, no shift that
#' ends with the real final two can be smaller than the published margin.
#'
#' Counts before the last few rarely matter and take much longer to search:
#' see `max_remaining`. Shifts at counts before that limit are not looked at,
#' so for the flows given the effective margin can be too large but never too
#' small. The flows are averages, and they can put it out either way.
#'
#' @section How sure is it?:
#' The flow model gives averages, and the shift found can hinge on them. If
#' `flows` was fitted with `boot` above 0, each seat is searched again with
#' every refit, after moving the seat's flows away from the average by as much
#' as real seats differ (the `spread` in [sc_flows()]). The interval is the
#' range of answers. Call [base::set.seed()] first for reproducible intervals.
#'
#' Two checks say how far to trust the answers. The first is New South Wales in
#' 2015, where the ballots were published and Blom, Stuckey and Teague (2018)
#' worked out the true smallest shift in all 93 seats. In five it was smaller
#' than the published margin. `sc_margins()` also reports five: four of those
#' and Davidson, by 25 votes. It misses Lismore, where 209 votes would have done
#' and it reports 1,172, because the preferences there were far from the
#' average. In four seats it reports fewer votes than were needed, the most in
#' Heffron: 5,385 against 5,824.
#'
#' The 90 per cent interval held the true margin in four of the five seats, all
#' but Lismore. It also held it in the other 88, but that says little: in most
#' of those the refits agree on the published margin and the interval has no
#' width. The flows came from the same 93 counts, so expect to do less well with flows
#' from another election.
#'
#' The second compares the modelled split of each federal bundle with the real
#' one, by the share that went to the candidate who received most of it. With
#' flows fitted on the same elections, 90 per cent ranges held that share 95 per
#' cent of the time with two candidates left and 91 per cent with three, but
#' about 82 per cent with four and 75 per cent with five. So treat the interval
#' as too narrow when `pivot_remaining` is 5, and when `flows` comes from other
#' elections, where the same figures ran from 55 to 95 per cent.
#'
#' @param x Count stages from [sc_stages()], or anything it accepts. Each seat
#'   must run to a final two.
#' @param flows An `sc_flows` object from [sc_flows()].
#' @param max_remaining The most candidates left at a count for a shift to be
#'   looked for there, 3 or more. The default, 5, covers the last three, the
#'   last four and the last five.
#' @param exhaust Share of each excluded candidate's ballots that exhaust. See
#'   [sc_count()].
#' @param level Coverage of the interval for the effective margin, used
#'   when `flows` carries resampled refits.
#'
#' @return A data frame with one row per seat and columns:
#'
#'   * `year`, `state`, `division`, `winner`, `winner_party`, `runner_up`,
#'     `runner_up_party`.
#'   * `tcp_margin`, the published margin, and `effective_margin`, the smallest
#'     shift found, in percentage points of the votes in the count at the time.
#'     They are equal when no earlier count offers a smaller shift.
#'   * `tcp_votes` and `effective_votes`, the same in votes. Each is the point
#'     at which the result ties.
#'   * `pivot_count` and `pivot_remaining`, the count at which the votes move
#'     and the number of candidates left at it, and `pivot_out`, the candidate
#'     who would go out there instead of the one who did (`NA` when the
#'     published margin is the smallest shift).
#'   * `alt_winner`, `alt_winner_party`, `alt_runner_up` and `alt_share`: who
#'     would win, who they would beat, and the winner's final share, all after
#'     the shift. `alt_share` is 50 when the last hurdle is the final count.
#'
#'   When `flows` carries resampled refits, also `effective_low` and
#'   `effective_high` (the interval for the effective margin), `early_prob`
#'   (the share of refits in which an earlier count offers a smaller shift than
#'   the published margin) and `alt_prob` (the share of refits in which the
#'   smallest shift elects `alt_winner`).
#' @references
#' Blom, M., Teague, V., Stuckey, P. J. and Tidhar, R. (2016). Efficient
#' computation of exact IRV margins. *ECAI 2016*, Frontiers in Artificial
#' Intelligence and Applications, IOS Press, 480-488.
#' \doi{10.3233/978-1-61499-672-9-480}
#'
#' Blom, M., Stuckey, P. J. and Teague, V. J. (2018). Computing the margin of
#' victory in preferential parliamentary elections. *Electronic Voting*,
#' Lecture Notes in Computer Science, Springer, 1-16.
#' \doi{10.1007/978-3-030-00419-4_1}
#'
#' Magrino, T. R., Rivest, R. L., Shen, E. and Wagner, D. (2011). Computing the
#' margin of victory in IRV elections. *2011 Electronic Voting Technology
#' Workshop / Workshop on Trustworthy Elections (EVT/WOTE '11)*, USENIX.
#' @export
#' @examples
#' st <- sc_stages(aec_dop[aec_dop$year == 2025, ])
#' fl <- sc_flows(st)
#' m <- sc_margins(st[st$division %in% c("Richmond", "Griffith", "Sydney"), ], fl)
#' m[, c("division", "winner_party", "tcp_margin", "effective_margin",
#'       "pivot_out", "alt_winner_party")]
sc_margins <- function(x, flows, max_remaining = 5, exhaust = NULL,
                       level = 0.9) {
  check_flows(flows)
  x <- as_stages(x)
  check_rows(x)
  max_remaining <- check_whole(max_remaining, "max_remaining", 3)
  if (!is.numeric(level) || length(level) != 1 || is.na(level) ||
      level <= 0 || level >= 1) {
    stop("`level` must be a single number between 0 and 1.", call. = FALSE)
  }
  live <- x[!x$excluded & (x$votes > 0 | x$count == 0), , drop = FALSE]
  key <- contest_key(live)
  check_candidates(live, paste(key, live$count, sep = "\r"))
  check_known(flows, live$group[live$remaining >= 3 &
                                  live$remaining <= max_remaining])
  ex <- exhaust_rates(exhaust, flows)
  if (is.null(flows$spread)) flows$spread <- 0 * flows$pooled

  pieces <- lapply(split(live, factor(key, unique(key))), function(s) {
    seat <- seat_counts(s, max_remaining)
    m <- seat_margin(seat, flows, ex)
    if (length(flows$draws)) {
      m <- cbind(m, seat_margin_boot(seat, m, flows, exhaust, level))
    }
    m
  })
  out <- do.call(rbind, pieces)
  out <- out[order(out$year, out$division), ]
  rownames(out) <- NULL
  out
}

# Internal -------------------------------------------------------------------

# The counts of one seat that the search uses: the final two, and every count
# with 3 to `max_remaining` candidates left, with who really went out next.
seat_counts <- function(s, max_remaining) {
  last <- max(s$count)
  fin <- s[s$count == last, ]
  if (nrow(fin) != 2) {
    stop("The count for ", s$division[1], " ends with ", nrow(fin),
         " candidate", if (nrow(fin) != 1) "s", ", not two. sc_margins() needs ",
         "counts that run to a final two.", call. = FALSE)
  }
  fin <- fin[order(-fin$votes), ]
  who <- s[!duplicated(s$candidate), c("candidate", "party", "group")]
  # The fewest candidates left with each one still in: 2 for the final two, 3
  # for the one who came third, and so on.
  left <- as.vector(tapply(s$remaining, factor(s$candidate, who$candidate), min))
  sizes <- as.vector(tapply(s$remaining, s$count, min))
  counts <- lapply(sort(unique(s$count), decreasing = TRUE), function(k) {
    st <- s[s$count == k, ]
    if (nrow(st) < 3 || nrow(st) > max_remaining) return(NULL)
    list(count = k, who = match(st$candidate, who$candidate), votes = st$votes)
  })
  if (any(diff(sort(sizes)) != 1)) {
    stop("The count for ", s$division[1], " does not lose one candidate at a ",
         "time. Is a count missing?", call. = FALSE)
  }
  list(id = s[1, c("year", "state", "division")], who = who, left = left,
       final = match(fin$candidate, who$candidate), votes = fin$votes,
       last = last, counts = counts[!vapply(counts, is.null, TRUE)])
}

# `shock` multiplies the weights for each pair of the seat's candidates.
seat_margin <- function(seat, flows, ex, shock = NULL) {
  total <- sum(seat$votes)
  best <- list(votes = (seat$votes[1] - seat$votes[2]) / 2, total = total,
               count = seat$last, n = 2L, out = NA_integer_,
               alt = seat$final[2:1], share = 50)
  # Latest count first, so that an earlier one is used only if it is cheaper.
  for (k in seat$counts) {
    group <- seat$who$group[k$who]
    w <- seat_weights(flows, group)
    if (!is.null(shock)) w <- w * shock[k$who, k$who]
    found <- cheapest_shift(k$votes, w, unname(ex[group]),
                            winner = match(seat$final[1], k$who),
                            left = seat$left[k$who], limit = best$votes)
    if (!is.null(found)) {
      best <- list(votes = found$votes, total = sum(k$votes), count = k$count,
                   n = length(k$who), out = k$who[found$order[1]],
                   alt = k$who[rev(found$order)[1:2]], share = found$share)
    }
  }
  who <- seat$who
  data.frame(
    seat$id,
    winner = who$candidate[seat$final[1]], winner_party = who$party[seat$final[1]],
    runner_up = who$candidate[seat$final[2]],
    runner_up_party = who$party[seat$final[2]],
    tcp_margin = 100 * seat$votes[1] / total - 50,
    effective_margin = 100 * best$votes / best$total,
    tcp_votes = (seat$votes[1] - seat$votes[2]) / 2,
    effective_votes = best$votes,
    pivot_count = best$count, pivot_remaining = best$n,
    pivot_out = who$candidate[best$out],
    alt_winner = who$candidate[best$alt[1]],
    alt_winner_party = who$party[best$alt[1]],
    alt_runner_up = who$candidate[best$alt[2]],
    alt_share = best$share, stringsAsFactors = FALSE, row.names = NULL
  )
}

# The fewest votes that must move between candidates for the count to run in
# some other order to a different final two and a different winner.
#
# votes: tallies now. w: weights, rows excluded, columns receiving. ex:
# exhaustion rate of each. winner: the real one. left: the fewest candidates
# left in the real count with each one still in; a set of m candidates is one
# the real count reached if none of them has `left` above m, and orders that
# come back to such a set are skipped. limit: only look for something cheaper.
#
# For a given order the tallies at every later count are linear in the tallies
# now (`tally` holds them, one row per candidate), so each "is lowest" and the
# final "is ahead" are linear constraints on the shift.
cheapest_shift <- function(votes, w, ex, winner, left, limit) {
  n <- length(votes)
  best <- NULL
  scale <- sum(votes) / 100
  v <- votes / scale
  limit <- limit / scale
  visit <- function(alive, tally, rows, order) {
    if (length(alive) == 2) {
      for (b in setdiff(alive, winner)) {
        a <- setdiff(alive, b)
        s <- smallest_shift(rbind(rows, tally[b, ] - tally[a, ]), v, limit)
        if (s$votes < limit - 1e-9) {
          limit <<- s$votes
          f <- as.vector(tally[c(b, a), ] %*% (v + s$shift))
          best <<- list(votes = s$votes * scale, order = c(order, a, b),
                        share = 100 * f[1] / sum(f))
        }
      }
      return(invisible())
    }
    m <- length(alive) - 1
    go <- alive[vapply(alive, function(i) max(left[setdiff(alive, i)]) > m, TRUE)]
    # A vote moved closes the gap between two candidates by at most two.
    if (!length(order)) go <- go[(v[go] - min(v)) / 2 < limit]
    if (!length(go)) return(invisible())
    need <- lapply(go, function(i) {
      others <- setdiff(alive, i)
      rbind(rows, tally[others, , drop = FALSE] -
              tally[rep(i, length(others)), , drop = FALSE])
    })
    cost <- vapply(need, function(r) smallest_shift(r, v, limit)$votes, 1)
    for (j in order(cost)) {
      if (cost[j] >= limit - 1e-9) break
      i <- go[j]
      rec <- setdiff(alive, i)
      p <- (1 - ex[i]) * w[i, rec] / sum(w[i, rec])
      t2 <- tally
      t2[rec, ] <- t2[rec, , drop = FALSE] + outer(p, tally[i, ])
      visit(rec, t2, need[[j]], c(order, i))
    }
    invisible()
  }
  visit(seq_len(n), diag(n), NULL, integer())
  best
}

# Least total votes moved so that rows %*% (v + shift) >= 0, with nothing
# created, destroyed or taken below zero. Solved by the dual simplex method
# from the "move nothing" start; stops early once the cost reaches `limit`.
# Taking a candidate below zero is rare, so it is ruled out only if it happens.
smallest_shift <- function(rows, v, limit = Inf, floor = FALSE) {
  n <- length(v)
  # shift = up - down. Cost counts votes gained. Constraints as a %*% y <= b.
  a <- rbind(cbind(-rows, rows), rep(c(1, -1), each = n), rep(c(-1, 1), each = n),
             if (floor) cbind(-diag(n), diag(n)))
  b <- c(as.vector(rows %*% v), 0, 0, if (floor) v)
  m <- length(b)
  basis <- 2 * n + seq_len(m)
  cost <- rep(c(1, 0), each = n)
  tab <- cbind(a, diag(m))
  cost <- c(cost, rep(0, m))
  spent <- 0
  eps <- 1e-9
  for (it in seq_len(5000)) {
    bad <- which(b < -eps)
    if (!length(bad)) {
      y <- numeric(2 * n + m)
      y[basis] <- pmax(b, 0)
      shift <- y[seq_len(n)] - y[n + seq_len(n)]
      if (!floor && any(v + shift < -eps)) {
        return(smallest_shift(rows, v, limit, floor = TRUE))
      }
      return(list(votes = spent, shift = shift))
    }
    if (spent >= limit) return(list(votes = Inf, shift = NULL))
    # Smallest index in and out, which cannot cycle (Bland's rule).
    r <- bad[which.min(basis[bad])]
    neg <- which(tab[r, ] < -eps)
    if (!length(neg)) return(list(votes = Inf, shift = NULL))
    ratio <- cost[neg] / -tab[r, neg]
    j <- neg[which(ratio <= min(ratio) + 1e-12)[1]]
    pr <- tab[r, ] / tab[r, j]
    br <- b[r] / tab[r, j]
    spent <- spent + cost[j] * br
    cost <- cost - cost[j] * pr
    b <- b - tab[, j] * br
    tab <- tab - outer(tab[, j], pr)
    tab[r, ] <- pr
    b[r] <- br
    basis[r] <- j
  }
  stop("The search for the smallest shift did not finish.", call. = FALSE)
}

# Search a seat again with each refit, with flows moved away from the average
# by as much as seats differ.
seat_margin_boot <- function(seat, m, flows, exhaust, level) {
  n <- nrow(seat$who)
  sd <- unname(flows$spread[seat$who$group])
  # Groups the flows do not know can only belong to candidates excluded before
  # the counts searched.
  sd[is.na(sd)] <- 0
  res <- lapply(flows$draws, function(d) {
    shock <- matrix(exp(stats::rnorm(n * n, sd = sd)), n)
    seat_margin(seat, d, exhaust_rates(exhaust, d), shock)
  })
  eff <- vapply(res, `[[`, 1, "effective_margin")
  early <- vapply(res, `[[`, 1L, "pivot_remaining") > 2
  a <- (1 - level) / 2
  q <- stats::quantile(eff, c(a, 1 - a), names = FALSE)
  data.frame(
    effective_low = q[1], effective_high = q[2], early_prob = mean(early),
    alt_prob = mean(vapply(res, `[[`, "", "alt_winner") == m$alt_winner)
  )
}
