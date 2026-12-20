#' Party groups used to pool preference flows
#'
#' Preference flows are estimated for groups of parties rather than for every
#' party code, because most minor parties stand too few candidates for their
#' own flows to be estimated. The major parties, the Greens, One Nation and
#' independents each form their own group. Minor parties are pooled into
#' `RIGHT`, `PROG` (progressive) or `OTH`.
#'
#' The table covers every party code that stood for the House of
#' Representatives from 2016 to 2025. Codes it does not list map to `OTH`.
#' Edit the returned table and pass it to [sc_group()] (or to the `groups`
#' argument of [sc_stages()]) to use your own grouping.
#'
#' @return A data frame with columns `party` (the AEC party code) and
#'   `group`.
#' @export
#' @examples
#' head(sc_party_groups())
#' table(sc_party_groups()$group)
sc_party_groups <- function() {
  g <- list(
    ALP = "ALP",
    LIB = c("LP", "LNP", "CLP"),
    NAT = "NP",
    GRN = c("GRN", "GVIC"),
    ON = "ON",
    IND = "IND",
    RIGHT = c(
      "UAPP", "CYA", "LDP", "LTP", "CDP", "FFP", "FFPA", "AUC", "FACN",
      "RUA", "CEC", "WAP", "ASP", "KAP", "GAP", "IMO", "GRPF", "ALA",
      "AFN", "DLP", "AUVA", "LAOL", "ODR", "PUP", "NCP", "ABFA", "AAPP",
      "CM", "JLN"
    ),
    PROG = c(
      "AJP", "HMP", "DRF", "SOPA", "SAL", "VNS", "FUT", "AUP", "REP",
      "ARTS", "SEP", "ASXP", "REAS", "AEQ", "CYC", "VEP", "PIR", "AUD",
      "IAP"
    ),
    OTH = c(
      "XEN", "SPP", "DHJP", "TNL", "SOL", "MAP", "BTA", "ADVP", "ARF",
      "GLT", "CRNT", "SMK", "CPP", "AWP", "DPDA", "FLUX", "TLOC"
    )
  )
  data.frame(
    party = unlist(g, use.names = FALSE),
    group = rep(names(g), lengths(g)),
    stringsAsFactors = FALSE
  )
}

#' Map party codes to flow groups
#'
#' @param party Character vector of AEC party codes, such as `"ALP"` or
#'   `"GVIC"`. Missing codes (candidates with no party) map to `IND`.
#' @param groups A data frame with columns `party` and `group`, such as the
#'   output of [sc_party_groups()].
#'
#' @return A character vector of groups, the same length as `party`. Codes
#'   not found in `groups` map to `OTH`.
#' @export
#' @examples
#' sc_group(c("ALP", "LNP", "GVIC", "AJP", "XYZ", NA))
sc_group <- function(party, groups = sc_party_groups()) {
  check_groups(groups)
  out <- groups$group[match(party, groups$party)]
  out[is.na(party) | party == ""] <- "IND"
  out[is.na(out)] <- "OTH"
  out
}

check_groups <- function(groups) {
  if (!is.data.frame(groups) || !all(c("party", "group") %in% names(groups))) {
    stop("`groups` must be a data frame with columns `party` and `group`.",
         call. = FALSE)
  }
  if (anyDuplicated(groups$party)) {
    stop("`groups` lists a party code more than once.", call. = FALSE)
  }
  invisible(groups)
}
