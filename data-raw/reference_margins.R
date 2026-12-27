# Reference answers for the sc_margins() tests, from a separate and much slower
# method: write out every order of exclusion at the last three, four and five,
# and find the cheapest shift for each with the GLPK linear programming solver.
# Needs Rglpk. Run from the package root: Rscript data-raw/reference_margins.R

devtools::load_all()
library(Rglpk)

perms <- function(x) {
  if (length(x) <= 1) return(list(x))
  do.call(c, lapply(seq_along(x), function(i) {
    lapply(perms(x[-i]), function(p) c(x[i], p))
  }))
}
orders <- lapply(1:5, function(n) perms(seq_len(n)))

# Fewest votes moved for candidates to go out in `ord`, the last one winning.
cheapest <- function(votes, group, ord, flows) {
  n <- length(votes)
  tally <- diag(n)
  need <- NULL
  alive <- rep(TRUE, n)
  for (k in seq_len(n - 2)) {
    i <- ord[k]
    for (j in setdiff(which(alive), i)) need <- rbind(need, tally[j, ] - tally[i, ])
    alive[i] <- FALSE
    rec <- which(alive)
    p <- flows$weights[group[i], group[rec]]
    p <- p / sum(p)
    for (r in seq_along(rec)) {
      tally[rec[r], ] <- tally[rec[r], ] + p[r] * tally[i, ]
    }
  }
  need <- rbind(need, tally[ord[n], ] - tally[ord[n - 1], ])
  m <- rbind(cbind(need, -need), c(rep(1, n), rep(-1, n)), cbind(diag(n), -diag(n)))
  s <- Rglpk_solve_LP(c(rep(1, n), rep(0, n)), m,
                      c(rep(">=", nrow(need)), "==", rep(">=", n)),
                      c(-need %*% votes, 0, -votes))
  if (s$status == 0) s$optimum else Inf
}

seat <- function(s, flows) {
  s <- s[!s$excluded, ]
  fin <- s[s$count == max(s$count), ]
  fin <- fin[order(-fin$votes), ]
  best <- (fin$votes[1] - fin$votes[2]) / 2
  for (n in 3:5) {
    z <- s[s$remaining == n, ]
    if (!nrow(z)) next
    total <- sum(z$votes)
    winner <- match(fin$candidate[1], z$candidate)
    real <- lapply(2:(n - 1), function(j) {
      sort(match(s$candidate[s$remaining == j], z$candidate))
    })
    for (o in orders[[n]]) {
      back <- any(vapply(2:(n - 1), function(j) {
        identical(sort(o[(n - j + 1):n]), real[[j - 1]])
      }, TRUE))
      if (o[n] == winner || back) next
      best <- min(best, cheapest(100 * z$votes / total, z$group, o, flows) * total / 100)
    }
  }
  data.frame(year = s$year[1], division = s$division[1], votes = round(best, 4))
}

st <- sc_stages(aec_dop)
out <- do.call(rbind, lapply(c(2016, 2019, 2022, 2025), function(y) {
  x <- st[st$year == y, ]
  flows <- sc_flows(x)
  do.call(rbind, lapply(split(x, x$division), seat, flows = flows))
}))
utils::write.csv(out, "tests/testthat/fixtures/margins-glpk.csv", row.names = FALSE)
message(nrow(out), " seats")
