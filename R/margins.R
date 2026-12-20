#' How close each seat came to a different winner
#'
#' The published margin is the winner's two-candidate-preferred vote minus
#' 50: the share of the formal vote that would have to move from the winner
#' to the runner-up at the final count to change the result. In a three- or
#' four-way contest the result can turn on an earlier count instead, when the
#' candidate who finished third is excluded ahead of someone else.
#'
#' `sc_margins()` tests every count with three or more candidates left. At
#' each one it moves just enough votes from the second-lowest candidate to
#' the lowest for the two to swap places, so a different candidate is
#' excluded, and replays the rest of the count with `flows`. If the replay
#' elects someone other than the unperturbed replay from the same count, the
#' votes moved are a route to a different winner. The effective margin is the
#' smallest route, counting the published margin as one.
#'
#' A count is only tested if replaying the rest of the count from it, without
#' moving any votes, elects the real winner. Where it does not, the flow
#' model cannot reproduce what happened from that point, and any route found
#' there would say more about the model than the seat; such counts are
#' tallied in `unreplayed`.
#'
#' Counts up to the tested stage are the real ones. Only the counts after it
#' are replayed, so the answer depends on the flow model only where the real
#' count never went.
#'
#' @param x Count stages from [sc_stages()], or anything it accepts.
#' @param flows An `sc_flows` object from [sc_flows()].
#'
#' @return A data frame with one row per seat and columns `year`, `state`,
#'   `division`, `winner`, `winner_party`, `runner_up`, `runner_up_party`,
#'   `tcp_margin` (published margin, percentage points), `effective_margin`
#'   (smallest route to a different winner, percentage points),
#'   `pivot_count` (the count at which that route starts; the final count
#'   when the published margin is the smallest route), `pivot_remaining`
#'   (candidates in the count at that point), `pivot_out` (the candidate who
#'   would have been excluded instead), `alt_winner`, `alt_winner_party` and
#'   `alt_share` (who would have won by that route and their final share,
#'   from the replay), `routes` (how many counts offer a route to a
#'   different winner) and `unreplayed` (counts skipped because the replay
#'   from them did not elect the real winner).
#' @export
#' @examples
#' st <- sc_stages(aec_dop[aec_dop$year == 2025, ])
#' fl <- sc_flows(st)
#' m <- sc_margins(st[st$division %in% c("Richmond", "Ryan", "Sydney"), ], fl)
#' m[, c("division", "winner_party", "tcp_margin", "effective_margin",
#'       "pivot_out", "alt_winner_party")]
sc_margins <- function(x, flows) {
  check_flows(flows)
  x <- as_stages(x)
  check_rows(x)
  pieces <- lapply(split(x, contest_key(x), drop = TRUE), seat_margin,
                   flows = flows)
  out <- do.call(rbind, pieces)
  out <- out[order(out$year, out$division), ]
  rownames(out) <- NULL
  out
}

seat_margin <- function(s, flows) {
  last <- max(s$count)
  fin <- s[s$count == last & !s$excluded, ]
  fin <- fin[order(-fin$votes), ]
  total <- sum(fin$votes)
  tcp_margin <- 100 * fin$votes[1] / total - 50

  best <- list(
    margin = tcp_margin, count = last, remaining = nrow(fin),
    out = fin$candidate[1], alt = fin$candidate[2], alt_party = fin$party[2],
    alt_share = 50 - tcp_margin
  )
  routes <- 0L
  unreliable <- 0L

  for (k in sort(unique(s$count))) {
    st <- s[s$count == k & !s$excluded & (s$votes > 0 | k == 0), ]
    if (nrow(st) < 3) next
    st <- st[order(st$votes), ]
    base <- run_count(st$votes, st$group, flows, to = 2)
    if (st$candidate[final_leader(base)] != fin$candidate[1]) {
      unreliable <- unreliable + 1L
      next
    }

    gap <- st$votes[2] - st$votes[1]
    move <- gap / 2 + 0.5
    v <- st$votes
    v[1] <- v[1] + move
    v[2] <- v[2] - move
    alt <- run_count(v, st$group, flows, to = 2)
    alt_win <- final_leader(alt)
    if (st$candidate[alt_win] == fin$candidate[1]) next

    routes <- routes + 1L
    margin <- 100 * move / sum(st$votes)
    if (margin < best$margin) {
      fv <- alt$votes[, ncol(alt$votes)]
      best <- list(
        margin = margin, count = k, remaining = nrow(st),
        out = st$candidate[2], alt = st$candidate[alt_win],
        alt_party = st$party[alt_win],
        alt_share = 100 * fv[alt_win] / sum(fv)
      )
    }
  }

  data.frame(
    year = s$year[1], state = s$state[1], division = s$division[1],
    winner = fin$candidate[1], winner_party = fin$party[1],
    runner_up = fin$candidate[2], runner_up_party = fin$party[2],
    tcp_margin = tcp_margin, effective_margin = best$margin,
    pivot_count = best$count, pivot_remaining = best$remaining,
    pivot_out = best$out, alt_winner = best$alt,
    alt_winner_party = best$alt_party, alt_share = best$alt_share,
    routes = routes, unreplayed = unreliable, stringsAsFactors = FALSE
  )
}

final_leader <- function(res) {
  fv <- res$votes[, ncol(res$votes)]
  alive <- is.na(res$out_at)
  which(alive)[which.max(fv[alive])]
}
