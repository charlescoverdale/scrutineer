#' Census profile of every SA1
#'
#' Downloads the Australian Bureau of Statistics Census General Community
#' Profile DataPack for Statistical Area Level 1 (SA1), from the 2021 or the
#' 2016 Census, and returns a profile of each SA1: who lives there, what they
#' studied, what language they speak at home, what they earn and whether they
#' rent. SA1s are the small areas (about 400 people) that the AEC uses to say
#' where each polling place's voters live, so these profiles join straight
#' onto [sc_sa1_votes()].
#'
#' Use the Census that matches the AEC's geography: the 2025 votes-by-SA1
#' file uses 2021 SA1s, and the 2019 and 2022 files use 2016 SA1s.
#'
#' The national file for 2021 is about 380 MB; a single state is much smaller.
#' The zip is kept in the cache folder,
#' `tools::R_user_dir("scrutineer", "cache")`, so it is downloaded once. Only
#' five tables are read from it. In 2021 they are G01 (selected person
#' characteristics), G02 (medians), G14 (religion), G37 (tenure) and G43
#' (labour force and education); in 2016 the same measures are in G01, G02,
#' G14, G33 and G40.
#'
#' The ABS randomly adjusts small cells to protect privacy, so a single SA1's
#' shares are noisy. A share is left out (`NA`) when fewer than 20 people
#' stand behind it, as are the medians of SA1s with fewer than 20 residents.
#' The profiles are meant to be added up, as [sc_catchments()] does, not read
#' one at a time.
#'
#' @param state `"AUS"` for the whole country (the default), or a state or
#'   territory abbreviation such as `"VIC"` for a smaller download.
#' @param year Census year: 2021 (the default) or 2016. The 2026 Census will
#'   be added once the ABS publishes its DataPacks.
#' @param path Optional path to a DataPack zip already downloaded from
#'   <https://www.abs.gov.au/census/find-census-data/datapacks> (General
#'   Community Profile, SA1, short headers, for `year`). Skips the download.
#' @param refresh Download again even if the zip is in the cache.
#'
#' @return A data frame with one row per SA1 and columns `sa1` (the 11-digit
#'   ASGS code; `NA` for 2016, whose DataPacks carry only the 7-digit code),
#'   `sa1_7` (the 7-digit code the AEC uses), `state`, `persons` and these
#'   percentages: `age_65_plus`, `born_overseas`, `other_language` (a
#'   language other than English used at home), `indigenous`, `year_12` (of
#'   those who stated their schooling), `degree` (bachelor degree or higher,
#'   of people 15 and over), `trade` (certificate III or IV, of people 15 and
#'   over), `unemployment` (of the labour force), `renting` and `mortgage` (of
#'   occupied private dwellings with a stated tenure) and `no_religion` (of
#'   those who answered); plus `median_age` and `household_income` (median
#'   weekly household income, AUD, in that Census's dollars).
#' @source Australian Bureau of Statistics, Census of Population and Housing
#'   2016 and 2021, General Community Profile DataPacks, CC BY 4.0.
#' @seealso [sc_sa1_votes()], [sc_catchments()]
#' @export
#' @examples
#' \donttest{
#' # The ACT file is one of the smallest; "AUS" is about 380 MB.
#' op <- options(scrutineer.cache_dir = file.path(tempdir(), "scrutineer"))
#' try({
#'   act <- sc_census("ACT")
#'   summary(act$degree)
#' })
#' options(op)
#' }
sc_census <- function(state = "AUS", year = 2021, path = NULL, refresh = FALSE) {
  state <- toupper(state)
  states <- c("AUS", "NSW", "VIC", "QLD", "SA", "WA", "TAS", "NT", "ACT", "OT")
  if (length(state) != 1 || !state %in% states) {
    stop("`state` must be one of ", paste(states, collapse = ", "), ".",
         call. = FALSE)
  }
  spec <- census_spec(year)
  if (is.null(path)) {
    file <- sprintf("%s_GCP_SA1_for_%s_short-header.zip", spec$year, state)
    url <- paste0("https://www.abs.gov.au/census/find-census-data/datapacks/",
                  "download/", file)
    path <- cache_download(url, file, refresh)
  }
  if (!file.exists(path)) stop("No file at `path`.", call. = FALSE)

  inside <- utils::unzip(path, list = TRUE)$Name
  want <- vapply(spec$tables, function(g) {
    hit <- grep(sprintf("_%s_[A-Z]+_SA1\\.csv$", g), inside, value = TRUE)
    if (length(hit) != 1) {
      stop("Can't find table ", g, " in the DataPack. Is it the ", spec$year,
           " General Community Profile for SA1?", call. = FALSE)
    }
    hit
  }, "")
  dir <- tempfile("scrutineer-census")
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  utils::unzip(path, files = want, exdir = dir)
  read <- function(f) {
    cc <- stats::setNames("character", spec$id)
    d <- utils::read.csv(file.path(dir, f), colClasses = cc, check.names = FALSE)
    names(d)[names(d) == spec$id] <- "id"
    hit <- names(d) %in% names(spec$rename)
    names(d)[hit] <- spec$rename[names(d)[hit]]
    d
  }
  tab <- lapply(stats::setNames(want, names(spec$tables)), read)
  census_profile(tab, seven = spec$seven)
}

# Where each measure sits in each Census's DataPack. Tables are named by
# their 2021 number; 2016 columns are renamed to their 2021 names.
census_spec <- function(year) {
  year <- suppressWarnings(as.integer(year))
  if (length(year) != 1 || is.na(year) || !year %in% c(2016L, 2021L)) {
    stop("`year` must be 2016 or 2021.", call. = FALSE)
  }
  if (year == 2021L) {
    list(year = year, id = "SA1_CODE_2021", seven = FALSE,
         tables = c(G01 = "G01", G02 = "G02", G14 = "G14", G37 = "G37",
                    G43 = "G43"),
         rename = character())
  } else {
    list(year = year, id = "SA1_7DIGITCODE_2016", seven = TRUE,
         tables = c(G01 = "G01", G02 = "G02", G14 = "G14", G37 = "G33",
                    G43 = "G40"),
         rename = c(
           Lang_spoken_home_Eng_only_P = "Lang_used_home_Eng_only_P",
           Lang_spoken_home_Oth_Lang_P = "Lang_used_home_Oth_Lang_P",
           Non_sch_quals_PostGrad_Dgre_P = "non_sch_qual_PostGrad_Dgre_P",
           Non_sch_quals_Gr_Dip_Gr_Crt_P = "non_sch_qual_Gr_Dip_Gr_Crt_P",
           Non_sch_quals_Bchelr_Degree_P = "non_sch_qual_Bchelr_Degree_P",
           Non_sch_quls_Cert3a4_Level_P = "non_sch_qual_Cert3a4_Level_P"
         ))
  }
}

# The profile from the five GCP tables, kept apart from the download so it
# can be tested.
census_profile <- function(tab, seven = FALSE) {
  ids <- tab$G01$id
  for (g in names(tab)) {
    if (!identical(tab[[g]]$id, ids)) {
      tab[[g]] <- tab[[g]][match(ids, tab[[g]]$id), , drop = FALSE]
    }
  }
  g01 <- tab$G01; g02 <- tab$G02; g14 <- tab$G14; g37 <- tab$G37; g43 <- tab$G43
  # The ABS perturbs small cells, so a share over fewer than 20 people is
  # noise (some exceed 100). Those are left out, as are the medians of SA1s
  # with fewer than 20 people.
  pct <- function(num, den) ifelse(den >= 20, pmin(100, 100 * num / den), NA_real_)
  small <- g01$Tot_P_P < 20
  zero_na <- function(x) { x[x == 0 | small] <- NA; x }

  school <- c("High_yr_schl_comp_Yr_12_eq_P", "High_yr_schl_comp_Yr_11_eq_P",
              "High_yr_schl_comp_Yr_10_eq_P", "High_yr_schl_comp_Yr_9_eq_P",
              "High_yr_schl_comp_Yr_8_belw_P", "High_yr_schl_comp_D_n_g_sch_P")
  tenure <- g37$Total_Total - g37$Ten_type_NS_Total
  religion <- g14$Tot_P - g14$Religious_affiliation_ns_P

  out <- data.frame(
    sa1 = if (seven) rep(NA_character_, length(ids)) else ids,
    sa1_7 = if (seven) ids else paste0(substr(ids, 1, 1), substr(ids, 6, 11)),
    state = state_from_code(substr(ids, 1, 1)),
    persons = g01$Tot_P_P,
    median_age = zero_na(g02$Median_age_persons),
    age_65_plus = pct(g01$Age_65_74_yr_P + g01$Age_75_84_yr_P + g01$Age_85ov_P,
                      g01$Tot_P_P),
    born_overseas = pct(g01$Birthplace_Elsewhere_P,
                        g01$Birthplace_Australia_P + g01$Birthplace_Elsewhere_P),
    other_language = pct(g01$Lang_used_home_Oth_Lang_P,
                         g01$Lang_used_home_Eng_only_P + g01$Lang_used_home_Oth_Lang_P),
    indigenous = pct(g01$Indigenous_P_Tot_P, g01$Tot_P_P),
    year_12 = pct(g01$High_yr_schl_comp_Yr_12_eq_P, rowSums(g01[, school])),
    degree = pct(g43$non_sch_qual_PostGrad_Dgre_P + g43$non_sch_qual_Gr_Dip_Gr_Crt_P +
                   g43$non_sch_qual_Bchelr_Degree_P, g43$P_15_yrs_over_P),
    trade = pct(g43$non_sch_qual_Cert3a4_Level_P, g43$P_15_yrs_over_P),
    unemployment = pct(g43$lfs_Unmplyed_lookng_for_wrk_P, g43$lfs_Tot_LF_P),
    household_income = zero_na(g02$Median_tot_hhd_inc_weekly),
    renting = pct(g37$R_Tot_Total, tenure),
    mortgage = pct(g37$O_MTG_Total, tenure),
    no_religion = pct(g14$SB_OSB_NRA_Tot_P, religion),
    stringsAsFactors = FALSE
  )
  rownames(out) <- NULL
  out
}

state_from_code <- function(d) {
  unname(c("1" = "NSW", "2" = "VIC", "3" = "QLD", "4" = "SA", "5" = "WA",
           "6" = "TAS", "7" = "NT", "8" = "ACT", "9" = "OT")[d])
}

# Census indicators that are percentages or medians, in display order.
census_measures <- function() {
  c("median_age", "age_65_plus", "born_overseas", "other_language",
    "indigenous", "year_12", "degree", "trade", "unemployment",
    "household_income", "renting", "mortgage", "no_religion")
}

#' Where each polling place's voters live
#'
#' Downloads the AEC's count of votes by SA1 and polling place for a federal
#' election: for every SA1, how many of its voters voted at each polling
#' place, each pre-poll centre, and by post, absent, provisional or
#' declaration pre-poll vote. It is the bridge between election results,
#' which are counted by polling place, and the Census, which is counted by
#' area.
#'
#' @param year Election year: 2019, 2022 or 2025.
#' @param refresh Download again even if the file is in the cache.
#'
#' @return A data frame with columns `year`, `state`, `division`, `sa1_7`
#'   (the 7-digit SA1 code), `polling_place_id` (0 for declaration votes),
#'   `polling_place`, `vote_type` (`"ordinary"`, `"pre-poll"` for pre-poll
#'   voting centres, `"postal"`, `"absent"`, `"provisional"` or
#'   `"declaration pre-poll"`) and `votes`.
#'
#'   SA1 codes follow the AEC's geography at the time: the 2025 file uses
#'   2021 SA1s, which match [sc_census()]; the 2019 and 2022 files use 2016
#'   SA1s, and 15 per cent of those codes, with nearly a fifth of the votes, no
#'   longer exist in 2021. Use `sc_census(year = 2016)` with them.
#' @source Australian Electoral Commission, CC BY 4.0.
#' @seealso [sc_census()], [sc_catchments()]
#' @export
#' @examples
#' \donttest{
#' op <- options(scrutineer.cache_dir = file.path(tempdir(), "scrutineer"))
#' try({
#'   v <- sc_sa1_votes(2025)
#'   tapply(v$votes, v$vote_type, sum)
#' })
#' options(op)
#' }
sc_sa1_votes <- function(year = 2025, refresh = FALSE) {
  urls <- c(
    "2019" = "https://www.aec.gov.au/Elections/federal_elections/2019/files/downloads/polling-place-by-sa1s-2019.csv",
    "2022" = "https://www.aec.gov.au/Elections/federal_elections/2022/files/downloads/2022-federal-election-votes-sa1.csv",
    "2025" = "https://www.aec.gov.au/election/fe25/files/downloads/sa1/2025-federal-election-votes-sa1-nat.zip"
  )
  if (length(year) != 1 || !as.character(year) %in% names(urls)) {
    stop("`year` must be one of ", paste(names(urls), collapse = ", "), ".",
         call. = FALSE)
  }
  url <- urls[[as.character(year)]]
  path <- cache_download(url, basename(url), refresh)
  if (grepl("\\.zip$", path)) {
    dir <- tempfile("scrutineer-sa1")
    on.exit(unlink(dir, recursive = TRUE), add = TRUE)
    csv <- grep("\\.csv$", utils::unzip(path, list = TRUE)$Name, value = TRUE)[1]
    utils::unzip(path, files = csv, exdir = dir)
    path <- file.path(dir, csv)
  }
  x <- utils::read.csv(path, colClasses = "character", na.strings = character())
  sa1_votes_tidy(x)
}

sa1_votes_tidy <- function(x) {
  names(x) <- tolower(names(x))
  names(x)[names(x) %in% c("sa1_id", "ccd_id")] <- "sa1_7"
  need <- c("year", "state_ab", "div_nm", "sa1_7", "pp_id", "pp_nm", "votes")
  miss <- setdiff(need, names(x))
  if (length(miss)) {
    stop("Unexpected AEC file layout; missing ", paste(miss, collapse = ", "),
         ".", call. = FALSE)
  }
  id <- as.integer(x$pp_id)
  name <- trimws(x$pp_nm)
  type <- ifelse(id != 0, ifelse(grepl("PPVC|PREPOLL|Pre-Poll", name, ignore.case = TRUE),
                                 "pre-poll", "ordinary"),
                 c(Absent = "absent", Postal = "postal", Provisional = "provisional",
                   `Pre-Poll` = "declaration pre-poll")[name])
  type[is.na(type)] <- "other"
  out <- data.frame(
    year = as.integer(x$year),
    state = x$state_ab,
    division = x$div_nm,
    sa1_7 = x$sa1_7,
    polling_place_id = id,
    polling_place = name,
    vote_type = unname(type),
    votes = as.numeric(x$votes),
    stringsAsFactors = FALSE
  )
  out[out$votes > 0, , drop = FALSE]
}

#' Census profile of each polling place or division
#'
#' Joins where voters live ([sc_sa1_votes()]) to who lives there
#' ([sc_census()]) and returns, for each polling place or division, the Census
#' profile of the neighbourhoods its voters came from. Each SA1 counts in proportion to
#' the votes it cast there, so a pre-poll centre that drew voters from across
#' a city gets the profile of where they live, not of its own street.
#'
#' Booths are the right unit for asking how a place's make-up relates to its
#' vote: their votes are counted, not estimated. The relationships are
#' between places, not people: a booth whose voters are more often graduates
#' voting Green more often does not show that the graduates did.
#'
#' @param votes Votes by SA1 from [sc_sa1_votes()].
#' @param census SA1 profiles from [sc_census()].
#' @param by `"polling_place"` (ordinary polling places and pre-poll centres)
#'   or `"division"` (all votes, including postal and other declaration
#'   votes).
#'
#' @return A data frame with one row per polling place (with `year`, `state`,
#'   `division`, `polling_place_id`, `polling_place` and `vote_type`) or per
#'   division (`year`, `state`, `division`), then `voters` (votes from SA1s
#'   with a Census profile), `matched` (those votes as a percentage of all
#'   votes) and the Census measures of [sc_census()], each a voter-weighted
#'   average. `matched` falls where voters live in SA1s that were empty or
#'   nearly so at the Census, such as new suburbs. Medians (`median_age`,
#'   `household_income`) are averaged across SA1s, so they approximate rather
#'   than equal the median of all voters.
#' @export
#' @examples
#' votes <- data.frame(
#'   year = 2025, state = "VIC", division = "Wills", sa1_7 = c("2100101", "2100102"),
#'   polling_place_id = 1L, polling_place = "Brunswick", vote_type = "ordinary",
#'   votes = c(300, 100)
#' )
#' census <- data.frame(sa1_7 = c("2100101", "2100102"), degree = c(50, 10))
#' sc_catchments(votes, census)
sc_catchments <- function(votes, census, by = c("polling_place", "division")) {
  by <- match.arg(by)
  if (!all(c("sa1_7", "votes") %in% names(votes))) {
    stop("`votes` must come from sc_sa1_votes().", call. = FALSE)
  }
  if (!"sa1_7" %in% names(census)) {
    stop("`census` must come from sc_census().", call. = FALSE)
  }
  measures <- intersect(census_measures(), names(census))
  if (!length(measures)) stop("`census` has no Census measures.", call. = FALSE)
  if (!nrow(votes) || sum(votes$votes, na.rm = TRUE) <= 0) {
    stop("`votes` has no votes to profile.", call. = FALSE)
  }

  keys <- if (by == "polling_place") {
    votes <- votes[votes$polling_place_id != 0, , drop = FALSE]
    c("year", "state", "division", "polling_place_id", "polling_place", "vote_type")
  } else {
    c("year", "state", "division")
  }
  keys <- intersect(keys, names(votes))
  grp <- do.call(paste, c(votes[keys], sep = "\r"))
  first <- !duplicated(grp)
  out <- votes[first, keys, drop = FALSE]
  g <- factor(grp, levels = grp[first])

  hit <- match(votes$sa1_7, census$sa1_7)
  usable <- rowSums(!is.na(census[measures])) > 0
  hit[!is.na(hit) & !usable[hit]] <- NA
  w <- votes$votes
  wm <- ifelse(is.na(hit), 0, w)
  all_votes <- as.numeric(rowsum(w, g))
  out$voters <- as.numeric(rowsum(wm, g))
  out$matched <- ifelse(all_votes > 0, 100 * out$voters / all_votes, NA_real_)
  share <- 100 * sum(wm) / sum(w)
  if (share < 95) {
    warning(sprintf(paste0("Only %.0f%% of votes have an SA1 profile in `census`. The ",
                           "AEC's 2019 and 2022 files use 2016 SA1 codes: ",
                           "use `sc_census(year = 2016)` for them."), share),
            call. = FALSE)
  }
  for (m in measures) {
    val <- census[[m]][hit]
    ok <- !is.na(val)
    num <- as.numeric(rowsum(ifelse(ok, wm * val, 0), g))
    den <- as.numeric(rowsum(ifelse(ok, wm, 0), g))
    out[[m]] <- ifelse(den > 0, num / den, NA_real_)
  }
  rownames(out) <- NULL
  out
}

cache_dir <- function() {
  getOption("scrutineer.cache_dir",
            default = tools::R_user_dir("scrutineer", "cache"))
}

cache_download <- function(url, file, refresh = FALSE) {
  dir <- cache_dir()
  path <- file.path(dir, file)
  if (file.exists(path) && !refresh && !is_web_page(path)) return(path)
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  op <- options(timeout = max(3600, getOption("timeout")))
  on.exit(options(op), add = TRUE)
  tmp <- paste0(path, ".part")
  message("Downloading ", file, " to ", dir)
  status <- tryCatch(
    utils::download.file(url, tmp, mode = "wb", quiet = TRUE,
                         headers = c(`User-Agent` = "scrutineer R package")),
    error = function(e) e
  )
  if (inherits(status, "error") || !identical(status, 0L)) {
    unlink(tmp)
    stop("Download failed: ", url,
         if (inherits(status, "error")) paste0("\n", conditionMessage(status)),
         call. = FALSE)
  }
  if (is_web_page(tmp)) {
    unlink(tmp)
    stop("Got a web page instead of ", file, ". The site may be offline or ",
         "the file may have moved: ", url,
         if (grepl("^https://results.aec.gov.au", url)) {
           "\n?sc_booth_votes says how to read the Internet Archive's copy."
         }, call. = FALSE)
  }
  file.rename(tmp, path)
  path
}

# The AEC redirects its results files to its home page when they are offline,
# which downloads without an error. No CSV or zip starts with "<".
# gzfile() also reads files that are not compressed.
is_web_page <- function(path) {
  con <- gzfile(path, "rb")
  on.exit(close(con))
  start <- readBin(con, "raw", n = 512L)
  start <- start[!start %in% as.raw(c(0xef, 0xbb, 0xbf, 0x09, 0x0a, 0x0d, 0x20))]
  length(start) > 0 && start[1] == as.raw(0x3c)
}

#' Clear the download cache
#'
#' [sc_census()], [sc_sa1_votes()] and [sc_booth_votes()] keep the files
#' they download, so later calls read them from disk. The Census DataPack for
#' all of Australia is about 380 MB. `sc_clear_cache()` deletes the files
#' scrutineer downloaded and nothing else.
#'
#' The cache lives in `tools::R_user_dir("scrutineer", "cache")`. Set
#' `options(scrutineer.cache_dir = )` to use another folder.
#'
#' @return The paths of the deleted files, invisibly.
#' @seealso [sc_census()], [sc_sa1_votes()], [sc_booth_votes()]
#' @export
#' @examples
#' op <- options(scrutineer.cache_dir = file.path(tempdir(), "scrutineer"))
#' sc_clear_cache()
#' options(op)
sc_clear_cache <- function() {
  dir <- cache_dir()
  pattern <- paste0("^(20[0-9]{2}_GCP_SA1_for_.*_short-header\\.zip|",
                    ".*federal-election-votes-sa1.*|",
                    "polling-place-by-sa1s-.*|",
                    "House.*ByPollingPlaceDownload-[0-9]+.*\\.csv)(\\.part)?$")
  files <- list.files(dir, pattern = pattern, full.names = TRUE)
  unlink(files)
  message("Removed ", length(files), " cached file",
          if (length(files) != 1) "s", " from ", dir, ".")
  invisible(files)
}
