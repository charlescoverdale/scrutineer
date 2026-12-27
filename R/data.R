#' Distributions of preferences, federal elections 2016 to 2025
#'
#' The full distribution of preferences for every House of Representatives
#' seat at the 2016, 2019, 2022 and 2025 federal elections, as published by
#' the Australian Electoral Commission. Count 0 holds first preferences; at
#' each later count one candidate is excluded and their ballots are
#' transferred. Rows for candidates excluded at an earlier count are dropped.
#'
#' @format A data frame with 21,575 rows and 11 columns:
#' \describe{
#'   \item{year}{Election year.}
#'   \item{state}{State or territory abbreviation.}
#'   \item{division}{Electoral division (seat).}
#'   \item{count}{Count number, 0 for first preferences.}
#'   \item{ballot_position}{Position on the ballot paper.}
#'   \item{candidate}{Given name and surname, as the AEC prints them. Two
#'     candidates have a single name.}
#'   \item{party}{AEC party code, `NA` for candidates with no party.}
#'   \item{party_name}{Party name.}
#'   \item{votes}{Ballots held after the count.}
#'   \item{transfer}{Ballots received at the count; negative for the
#'     candidate excluded at that count.}
#'   \item{elected}{`TRUE` for the winning candidate.}
#' }
#' @source Australian Electoral Commission, House of Representatives
#'   distribution of preferences downloads,
#'   <https://results.aec.gov.au>, licensed under CC BY 4.0. See
#'   `data-raw/aec_dop.R` in the source repository.
"aec_dop"

#' Census profile and first preferences of every polling place, 2025
#'
#' One row per polling place and pre-poll voting centre at the 2025 federal
#' election: its first preference votes by party group, and the 2021 Census
#' profile of the neighbourhoods its voters came from. The profile weights each SA1 by the
#' votes it cast at that polling place, using the AEC's count of votes by
#' SA1, so a pre-poll centre gets the profile of the places its voters came from
#' across its region. Built with [sc_sa1_votes()], [sc_census()] and
#' [sc_catchments()]; see `data-raw/booth_census.R`.
#'
#' Relationships in this table are between places, not people, and a
#' neighbourhood's profile includes residents who did not vote.
#'
#' @format A data frame with 8,912 rows and 31 columns:
#' \describe{
#'   \item{year}{Election year (2025).}
#'   \item{state}{State or territory abbreviation.}
#'   \item{division}{Electoral division.}
#'   \item{polling_place_id}{AEC polling place identifier. Most numbers carry
#'     over from one election to the next, but the place behind one can be
#'     renamed or moved.}
#'   \item{polling_place}{Polling place name.}
#'   \item{vote_type}{`"ordinary"` (election-day polling place) or
#'     `"pre-poll"` (pre-poll voting centre).}
#'   \item{formal}{Formal ordinary votes counted there.}
#'   \item{fp_alp, fp_lib, fp_nat, fp_grn, fp_on, fp_ind, fp_right,
#'     fp_prog, fp_oth}{First preference share by party group (percent of
#'     formal votes); see [sc_party_groups()].}
#'   \item{voters}{Votes from SA1s with a Census profile.}
#'   \item{matched}{Those votes as a percentage of all votes cast there.}
#'   \item{median_age, age_65_plus, born_overseas, other_language,
#'     indigenous, year_12, degree, trade, unemployment, household_income,
#'     renting, mortgage, no_religion}{Census measures, as described in
#'     [sc_census()], averaged over voters.}
#' }
#' @source Australian Electoral Commission (votes by SA1, first preferences
#'   by polling place) and Australian Bureau of Statistics (2021 Census
#'   General Community Profile DataPack), both CC BY 4.0.
"booth_census"

#' Census profile of every division, 2025
#'
#' The 2021 Census profile of each of the 150 divisions on the boundaries
#' used at the 2025 federal election, built from the AEC's count of votes by
#' SA1 (all votes, including postal and other declaration votes). Because
#' the profile is built from where voters actually live, it follows the 2025
#' boundaries rather than the 2021 Census's electorates.
#'
#' @format A data frame with 150 rows and 18 columns: `year`, `state`,
#'   `division`, `voters`, `matched` and the Census measures of
#'   [sc_census()], averaged over voters.
#' @source Australian Electoral Commission and Australian Bureau of
#'   Statistics, both CC BY 4.0. See `data-raw/booth_census.R`.
"division_census"

#' Community independents supported by Climate 200, 2022 and 2025
#'
#' The independent candidates for the House of Representatives that Climate
#' 200 listed as candidates it supported at the 2022 and 2025 federal
#' elections, with their names and seats as in [aec_dop], in the group
#' `TEAL`. Pass it to [sc_regroup()] to estimate their preference flows
#' apart from other independents.
#'
#' Support from Climate 200 is used as an observable marker of a
#' "community" or "teal" independent; it is not a claim about any
#' candidate's views. Rebekha Sharkie (Mayo), also supported, is left out
#' because she stood for Centre Alliance. No list for 2019 could be
#' verified, so 2019 independents stay in `IND`.
#'
#' @format A data frame with 53 rows (19 for 2022, 34 for 2025) and 5
#'   columns: `year`, `state`, `division`, `candidate` and `group`
#'   (`"TEAL"`).
#' @source Climate 200's published list of the candidates it supported, as the
#'   Internet Archive saved it on
#'   [21 May 2022](https://web.archive.org/web/20220521025054/https://www.climate200.com.au/candidates)
#'   and
#'   [30 April 2025](https://web.archive.org/web/20250430130553/https://www.climate200.com.au/candidates),
#'   matched to AEC candidate names. See `data-raw/community_independents.R` in
#'   the source repository.
"community_independents"
