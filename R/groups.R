#' Party groups used to pool preference flows
#'
#' Preference flows are estimated for groups of parties rather than for every
#' party code, because most minor parties stand too few candidates for their
#' own flows to be estimated. The major parties, the Greens, One Nation and
#' independents each form their own group. Minor parties are pooled into
#' `RIGHT`, `PROG` (progressive) or `OTH`. That sorting is the package author's
#' judgement of where each party's voters and preferences tend to sit, not a
#' classification published by anyone. Candidates the AEC lists as not
#' affiliated (`NAFD`, or no code) count as independents.
#'
#' The table covers every party code that stood for the House of
#' Representatives from 2016 to 2025. Anything it does not list maps to `OTH`,
#' with a warning. Edit the returned table and pass it to [sc_group()] (or to the
#' `groups` argument of [sc_stages()]) to use your own grouping.
#'
#' State commissions do not use the AEC's codes. In New South Wales `"LAB"` is
#' Labor, `"LIB"` the Liberals and `"CLP"` Country Labor, which here is the Country
#' Liberal Party. Give state counts the AEC's codes, or a table of your own, first.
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
    IND = c("IND", "NAFD"),
    RIGHT = c(
      "UAPP", "CYA", "LDP", "LTP", "CDP", "FFP", "FFPA", "AUC", "FACN",
      "RUA", "CEC", "WAP", "ASP", "KAP", "GAP", "IMO", "GRPF", "ALA",
      "AFN", "DLP", "AUVA", "LAOL", "ODR", "PUP", "NCP", "ABFA", "AAPP",
      "CM", "JLN"
    ),
    PROG = c(
      "AJP", "HMP", "DRF", "SOPA", "SAL", "VNS", "FUT", "AUP", "REP",
      "ARTS", "TAP", "SEP", "ASXP", "REAS", "AEQ", "CYC", "VEP", "PIR",
      "AUD", "IAP"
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
#'   not found in `groups` map to `OTH`, with a warning that names the first five. Names
#'   such as `"Labor"` are not codes.
#' @export
#' @examples
#' sc_group(c("ALP", "LNP", "GVIC", "AJP", NA))
#'
#' # A state count with other names for the parties
#' parties <- data.frame(party = c("Labor", "Liberal"), group = c("ALP", "LIB"))
#' sc_group(c("Labor", "Liberal", "GRN"), rbind(sc_party_groups(), parties))
sc_group <- function(party, groups = sc_party_groups()) {
  check_groups(groups)
  out <- groups$group[match(party, groups$party)]
  out[is.na(party) | party == ""] <- "IND"
  lost <- unique(as.character(party)[is.na(out)])
  if (length(lost)) {
    more <- length(lost) - 5
    warning("Not in the table of parties, so put in the group \"OTH\" with the small ",
            "parties: ", paste0('"', utils::head(lost, 5), '"', collapse = ", "),
            if (more > 0) paste(" and", more, "more"),
            ". The table has the AEC's codes, such as \"ALP\" and \"LP\". Recode the ",
            "parties, or add them to the table: see ?sc_group.", call. = FALSE)
  }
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

#' Put chosen candidates in a group of their own
#'
#' Party groups pool every independent into one group, `IND`, but
#' independents are not alike: a well-funded community independent in a
#' wealthy city seat draws preferences, and passes them on, quite unlike a
#' local independent in a regional seat. `sc_regroup()` moves named
#' candidates into a group of their own, so [sc_flows()] estimates their
#' flows separately.
#'
#' The bundled [community_independents] lists the independents Climate 200
#' supported at the 2022 and 2025 elections, in the group `TEAL`. Any table in
#' the same shape works, for example to separate a party's breakaway
#' candidates.
#'
#' @param x A data frame with one row per candidate (per count or per
#'   polling place), with columns `division`, `candidate` and `party` or
#'   `group`, and optionally `year`: the bundled [aec_dop], the output of
#'   [sc_stages()] or of [sc_booth_votes()].
#' @param candidates A data frame with columns `division`, `candidate` and
#'   `group`, and optionally `year`, naming the candidates to move.
#'   Names must be spelt as in `x`; the AEC writes surnames in capitals, as in
#'   `"Justine ELLIOT"`. Rows for seats that are not in `x` are ignored. A
#'   warning lists any other row that matches nobody. With two-candidate votes
#'   it also lists those who missed the final two.
#' @param groups Party groups used to fill the `group` column when `x` has
#'   none. See [sc_party_groups()].
#'
#' @return `x`, with a `group` column in which the named candidates have the
#'   group given in `candidates`.
#' @export
#' @examples
#' dop <- sc_regroup(aec_dop[aec_dop$year == 2025, ], community_independents)
#' table(dop$group[dop$count == 0])
#' fl <- sc_flows(sc_stages(dop))
#' sc_split(fl, "TEAL", c("ALP", "LIB"))
#' sc_split(fl, "IND", c("ALP", "LIB"))
sc_regroup <- function(x, candidates, groups = sc_party_groups()) {
  if (!is.data.frame(x) || !all(c("division", "candidate") %in% names(x))) {
    stop("`x` must be a data frame with columns `division` and `candidate`.",
         call. = FALSE)
  }
  if (!is.data.frame(candidates) ||
      !all(c("division", "candidate", "group") %in% names(candidates))) {
    stop("`candidates` must be a data frame with columns `division`, ",
         "`candidate` and `group`.", call. = FALSE)
  }
  if (!"group" %in% names(x)) {
    if (!"party" %in% names(x)) {
      stop("`x` needs a `party` or a `group` column.", call. = FALSE)
    }
    x$group <- sc_group(x$party, groups)
  }
  x$group <- as.character(x$group) # a factor would not take a new group
  use_year <- "year" %in% names(candidates) && !all(is.na(x$year))
  key <- function(d) {
    if (use_year) paste(d$year, d$division, d$candidate, sep = "\r")
    else paste(d$division, d$candidate, sep = "\r")
  }
  ck <- key(candidates)
  if (anyDuplicated(ck)) {
    stop("`candidates` names a candidate more than once.", call. = FALSE)
  }
  hit <- match(key(x), ck)
  check_found(x, candidates, !ck %in% key(x), use_year)
  x$group[!is.na(hit)] <- as.character(candidates$group)[hit[!is.na(hit)]]
  x
}

# A row of `candidates` that matches nobody is fine when its seat is not in `x`:
# a list can cover more elections or seats. When the seat is there, or the same
# name is there in another seat, something is misspelt.
check_found <- function(x, candidates, lost, use_year) {
  known <- function(col) {
    k <- function(d) if (use_year) paste(d$year, d[[col]], sep = "\r") else as.character(d[[col]])
    k(candidates) %in% k(x)
  }
  lost <- lost & (known("division") | known("candidate"))
  if (!any(lost)) return(invisible(x))
  who <- paste0(candidates$candidate[lost], " (", candidates$division[lost], ")")
  more <- length(who) - 5
  warning("Not found in `x`, so not moved: ", paste(utils::head(who, 5), collapse = ", "),
          if (more > 0) paste(" and", more, "more"),
          ". Either they are not in these counts, or the spelling differs: `x` has, for ",
          "example, \"", x$candidate[1], "\" (", x$division[1], ").", call. = FALSE)
}
