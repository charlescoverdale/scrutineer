#' Test a flow model against real counts
#'
#' Replays each seat's count from first preferences with `flows` and compares
#' the replay with the real distribution of preferences: did it pick the
#' right final two, the right winner, and how far was its
#' two-candidate-preferred vote from the real one?
#'
#' For an honest test, fit the flows on earlier elections than the one being
#' tested, as in the example.
#'
#' @param x Count stages from [sc_stages()] for the elections to test.
#' @param flows An `sc_flows` object from [sc_flows()].
#'
#' @return A data frame with one row per seat and columns `year`, `division`,
#'   `winner`, `predicted_winner`, `winner_correct`, `final_two`,
#'   `predicted_final_two`, `final_two_correct`, `tcp` (the real winner's
#'   final share) and `predicted_tcp` (that candidate's share in the replay,
#'   `NA` when the replay ends with a different pair).
#' @export
#' @examples
#' st <- sc_stages(aec_dop)
#' fl <- sc_flows(st[st$year < 2025, ])
#' bt <- sc_backtest(st[st$year == 2025, ], fl)
#' mean(bt$winner_correct)
#' mean(bt$final_two_correct)
#' mean(abs(bt$tcp - bt$predicted_tcp), na.rm = TRUE)
sc_backtest <- function(x, flows) {
  check_flows(flows)
  x <- as_stages(x)
  check_rows(x)
  first <- x[x$count == 0, ]
  sim <- sc_count(first, flows, to = 2)

  final_of <- function(s) {
    s <- s[s$count == max(s$count) & !s$excluded, ]
    s[order(-s$votes), ]
  }
  real <- lapply(split(x, contest_key(x), drop = TRUE), final_of)
  pred <- lapply(split(sim, contest_key(sim), drop = TRUE), final_of)
  keys <- intersect(names(real), names(pred))

  rows <- lapply(keys, function(k) {
    r <- real[[k]]
    p <- pred[[k]]
    pair <- paste(sort(r$candidate), collapse = " v ")
    ppair <- paste(sort(p$candidate), collapse = " v ")
    tcp <- 100 * r$votes[1] / sum(r$votes)
    ptcp <- if (pair == ppair) {
      100 * p$votes[p$candidate == r$candidate[1]] / sum(p$votes)
    } else {
      NA_real_
    }
    data.frame(
      year = r$year[1], division = r$division[1],
      winner = r$candidate[1], predicted_winner = p$candidate[1],
      winner_correct = r$candidate[1] == p$candidate[1],
      final_two = pair, predicted_final_two = ppair,
      final_two_correct = pair == ppair,
      tcp = tcp, predicted_tcp = ptcp, stringsAsFactors = FALSE
    )
  })
  out <- do.call(rbind, rows)
  out <- out[order(out$year, out$division), ]
  rownames(out) <- NULL
  out
}
