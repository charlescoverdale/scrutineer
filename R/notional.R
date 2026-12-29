#' Votes on other boundaries
#'
#' Estimates how an election's votes fall on boundaries it was not counted
#' on: new divisions after a redistribution, state electorates, local
#' government areas or any other set of areas built from SA1s.
#'
#' Each SA1's votes at a polling place (from [sc_sa1_votes()]) are split in
#' the proportions that polling place recorded (from [sc_booth_votes()]).
#' Declaration votes (postal, absent, provisional and declaration pre-poll),
#' and votes at polling places with no results, are split in the
#' proportions of that SA1's other votes, or of its division's polling
#' places when it has none. The SA1 estimates are then added up over
#' `regions`. The method assumes that an SA1's voters vote like the rest of
#' the polling place they used.
#'
#' The result is a first preference count, one row per region per group (or
#' party), ready for [sc_count()]: `sc_count(sc_notional(...), flows)` gives
#' a notional two-candidate-preferred count on the new boundaries. Pass the
#' two-candidate-preferred count by polling place
#' (`sc_booth_votes(type = "tcp")`) and `by = "party"` for the notional
#' two-party-preferred vote instead.
#'
#' @section How far out is it?:
#' Put back into its own 150 seats, where the full count is known, the 2025 vote
#' comes out 0.3 points from the real first preference shares on average. The
#' Liberals come out 0.5 points too low on average and 2.9 too low in the worst
#' seat (Macnamara), because the votes that are not counted at polling places
#' lean more to them than the SA1s' other votes do. That is the error from
#' declaration votes. On other boundaries, assuming that an SA1's voters vote
#' like the rest of their polling place adds to it.
#'
#' @param booths Votes by polling place, from [sc_booth_votes()], with
#'   columns `division`, `polling_place_id`, `votes` and `party` or `group`.
#' @param votes Votes by SA1 and polling place for the same election, from
#'   [sc_sa1_votes()].
#' @param regions Optional data frame mapping SA1s to regions, with columns
#'   `sa1_7` (in the SA1 edition of `votes`: 2021 SA1s for 2025, 2016 SA1s
#'   for 2019 and 2022) and `region`, and optionally `weight`, the share of
#'   the SA1's voters in that region (1 if not given; an SA1 split between
#'   regions has one row per region). SA1s not in `regions` are left out.
#'   If `NULL`, each SA1 is its own region.
#' @param by `"group"` (the default) to count by party group, or `"party"`
#'   to count by party code. Two candidates of the same group or party in a
#'   division are added together, and so are independents from different
#'   divisions that fall in the same region.
#' @param groups Party groups used when `booths` has no `group` column. See
#'   [sc_party_groups()].
#'
#' @return A data frame with one row per region per group (or party) and
#'   columns `year`, `division` (the region), `candidate` and `group` (or
#'   `party`), `votes` (estimated votes, fractional) and `share` (percent of
#'   the region's votes). The AEC's votes by SA1 count every ballot, formal
#'   or not, so `votes` runs 5 to 6 per cent above the formal vote; the
#'   shares are shares of formal votes.
#' @seealso [sc_count()], [sc_booth_votes()], [sc_sa1_votes()]
#' @export
#' @examples
#' booths <- data.frame(
#'   year = 2025, division = "Wills", polling_place_id = c(1L, 1L, 2L, 2L),
#'   party = c("ALP", "GRN", "ALP", "GRN"), votes = c(60, 40, 30, 70)
#' )
#' votes <- data.frame(
#'   year = 2025, division = "Wills", sa1_7 = c("2100101", "2100101", "2100102"),
#'   polling_place_id = c(1L, 0L, 2L), votes = c(100, 20, 50)
#' )
#' regions <- data.frame(sa1_7 = c("2100101", "2100102"), region = c("North", "South"))
#' sc_notional(booths, votes, regions)
sc_notional <- function(booths, votes, regions = NULL, by = c("group", "party"),
                        groups = sc_party_groups()) {
  by <- match.arg(by)
  if (!is.data.frame(booths) ||
      !all(c("division", "polling_place_id", "votes") %in% names(booths))) {
    stop("`booths` must come from sc_booth_votes().", call. = FALSE)
  }
  if (!is.data.frame(votes) ||
      !all(c("division", "sa1_7", "polling_place_id", "votes") %in% names(votes))) {
    stop("`votes` must come from sc_sa1_votes().", call. = FALSE)
  }
  if (by == "group" && !"group" %in% names(booths)) {
    if (!"party" %in% names(booths)) {
      stop("`booths` needs a `party` or a `group` column.", call. = FALSE)
    }
    booths$group <- sc_group(booths$party, groups)
  }
  if (!by %in% names(booths)) {
    stop("`booths` has no `", by, "` column.", call. = FALSE)
  }
  booths <- booths[!is.na(booths$votes) & booths$votes > 0, , drop = FALSE]
  votes <- votes[!is.na(votes$votes) & votes$votes > 0, , drop = FALSE]
  if (!nrow(booths)) stop("`booths` has no votes.", call. = FALSE)
  if (!nrow(votes)) stop("`votes` has no votes.", call. = FALSE)
  if (!is.null(regions)) {
    if (!is.data.frame(regions) || !all(c("sa1_7", "region") %in% names(regions))) {
      stop("`regions` must be a data frame with columns `sa1_7` and `region`.",
           call. = FALSE)
    }
    regions$sa1_7 <- as.character(regions$sa1_7)
    if (anyNA(regions$sa1_7) || anyNA(regions$region)) {
      stop("`regions` has missing SA1s or region names.", call. = FALSE)
    }
    if (anyDuplicated(regions[c("sa1_7", "region")])) {
      stop("`regions` lists an SA1 in the same region more than once.",
           call. = FALSE)
    }
    if (!"weight" %in% names(regions)) {
      if (anyDuplicated(regions$sa1_7)) {
        stop("`regions` puts an SA1 in more than one region. Give a `weight` ",
             "column with the share of its voters in each.", call. = FALSE)
      }
      regions$weight <- 1
    }
    if (!is.numeric(regions$weight) || anyNA(regions$weight) ||
        any(regions$weight < 0)) {
      stop("`regions$weight` must be non-negative numbers.", call. = FALSE)
    }
    if (any(rowsum(regions$weight, regions$sa1_7) > 1 + 1e-6)) {
      stop("`regions$weight` adds up to more than 1 for some SA1s.",
           call. = FALSE)
    }
  }

  booths[[by]] <- as.character(booths[[by]])
  booths[[by]][is.na(booths[[by]])] <- "NA"
  cats <- sort(unique(booths[[by]]))

  # Shares at each polling place, and across each division's polling places.
  bkey <- paste(booths$division, booths$polling_place_id, sep = "\r")
  bmat <- share_matrix(bkey, booths[[by]], booths$votes, cats)
  dmat <- share_matrix(booths$division, booths[[by]], booths$votes, cats)

  # Ordinary votes split by their polling place.
  vkey <- paste(votes$division, votes$polling_place_id, sep = "\r")
  hit <- match(vkey, rownames(bmat))
  hit[votes$polling_place_id == 0] <- NA
  sa1 <- factor(votes$sa1_7, unique(votes$sa1_7))
  ord <- !is.na(hit)
  est <- matrix(0, nlevels(sa1), length(cats), dimnames = list(levels(sa1), cats))
  if (any(ord)) {
    part <- rowsum(votes$votes[ord] * bmat[hit[ord], , drop = FALSE],
                   sa1[ord], reorder = FALSE)
    est[rownames(part), ] <- part
  }

  # Everything else split like the SA1's ordinary votes, or its division's.
  rest <- !ord
  if (any(rest)) {
    own <- est / pmax(rowSums(est), 1e-12)
    idx <- match(as.character(sa1[rest]), rownames(est))
    mix <- own[idx, , drop = FALSE]
    none <- rowSums(est)[idx] <= 0
    dhit <- match(votes$division[rest], rownames(dmat))
    if (any(none)) {
      mix[none, ] <- dmat[dhit[none], , drop = FALSE]
    }
    lost <- is.na(rowSums(mix))
    mix[lost, ] <- 0
    add <- rowsum(votes$votes[rest] * mix, sa1[rest], reorder = FALSE)
    est[rownames(add), ] <- est[rownames(add), , drop = FALSE] + add
  }

  # Add up over regions.
  if (is.null(regions)) {
    regions <- data.frame(sa1_7 = rownames(est), region = rownames(est),
                          weight = 1, stringsAsFactors = FALSE)
  }
  r <- match(regions$sa1_7, rownames(est))
  ok <- !is.na(r)
  if (!any(ok)) stop("No SA1 in `regions` has votes.", call. = FALSE)
  if (mean(ok) < 0.9) {
    warning(sprintf(paste0("Only %.0f%% of the SA1s in `regions` have votes. ",
                           "Check they are the edition `votes` uses: 2021 SA1s ",
                           "for 2025, 2016 SA1s for 2019 and 2022."),
                    100 * mean(ok)), call. = FALSE)
  }
  reg <- rowsum(regions$weight[ok] * est[r[ok], , drop = FALSE],
                as.character(regions$region[ok]))

  n_reg <- nrow(reg)
  year <- if ("year" %in% names(votes)) votes$year[1] else NA_integer_
  out <- data.frame(
    year = rep(year, n_reg * length(cats)),
    division = rep(rownames(reg), times = length(cats)),
    candidate = rep(cats, each = n_reg),
    votes = as.vector(reg),
    stringsAsFactors = FALSE
  )
  out[[by]] <- out$candidate
  out$share <- 100 * out$votes / stats::ave(out$votes, out$division, FUN = sum)
  out <- out[out$votes > 0, c("year", "division", "candidate", by, "votes",
                              "share")]
  out <- out[order(out$division, -out$votes), ]
  rownames(out) <- NULL
  out
}

share_matrix <- function(key, cat, votes, cats) {
  f <- factor(key, unique(key))
  m <- matrix(0, nlevels(f), length(cats), dimnames = list(levels(f), cats))
  agg <- rowsum(votes, paste(as.integer(f), match(cat, cats), sep = "\r"))
  ij <- do.call(rbind, strsplit(rownames(agg), "\r", fixed = TRUE))
  m[cbind(as.integer(ij[, 1]), as.integer(ij[, 2]))] <- agg[, 1]
  m / rowSums(m)
}
