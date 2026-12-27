census_tables <- function() {
  ids <- c("10102100701", "20101100101")
  n <- function(...) c(...)
  list(
    G01 = data.frame(
      id = ids, Tot_P_P = n(400, 10),
      Age_65_74_yr_P = n(40, 1), Age_75_84_yr_P = n(20, 1), Age_85ov_P = n(0, 0),
      Birthplace_Australia_P = n(300, 5), Birthplace_Elsewhere_P = n(100, 5),
      Lang_used_home_Eng_only_P = n(320, 9), Lang_used_home_Oth_Lang_P = n(80, 1),
      Indigenous_P_Tot_P = n(8, 0),
      High_yr_schl_comp_Yr_12_eq_P = n(150, 3), High_yr_schl_comp_Yr_11_eq_P = n(50, 1),
      High_yr_schl_comp_Yr_10_eq_P = n(50, 1), High_yr_schl_comp_Yr_9_eq_P = n(25, 0),
      High_yr_schl_comp_Yr_8_belw_P = n(25, 0), High_yr_schl_comp_D_n_g_sch_P = n(0, 0)
    ),
    G02 = data.frame(id = rev(ids), Median_age_persons = n(60, 41),
                     Median_tot_hhd_inc_weekly = n(900, 1800)),
    G14 = data.frame(id = ids, SB_OSB_NRA_Tot_P = n(150, 4),
                     Tot_P = n(400, 10), Religious_affiliation_ns_P = n(100, 0)),
    G37 = data.frame(id = ids, R_Tot_Total = n(40, 1), O_MTG_Total = n(60, 2),
                     Total_Total = n(160, 4), Ten_type_NS_Total = n(10, 0)),
    G43 = data.frame(
      id = ids, P_15_yrs_over_P = n(320, 8),
      non_sch_qual_PostGrad_Dgre_P = n(32, 1), non_sch_qual_Gr_Dip_Gr_Crt_P = n(16, 0),
      non_sch_qual_Bchelr_Degree_P = n(48, 2), non_sch_qual_Cert3a4_Level_P = n(64, 2),
      lfs_Unmplyed_lookng_for_wrk_P = n(10, 1), lfs_Tot_LF_P = n(200, 5)
    )
  )
}

test_that("census_profile computes shares and codes", {
  p <- census_profile(census_tables())
  expect_equal(p$sa1_7, c("1100701", "2100101"))
  expect_equal(p$state, c("NSW", "VIC"))
  expect_equal(p$degree[1], 30)
  expect_equal(p$trade[1], 20)
  expect_equal(p$year_12[1], 50)
  expect_equal(p$unemployment[1], 5)
  expect_equal(p$renting[1], 100 * 40 / 150)
  expect_equal(p$no_religion[1], 50)
  expect_equal(p$age_65_plus[1], 15)
  # G02 rows arrive in a different order and are matched by code
  expect_equal(p$median_age[1], 41)
  expect_equal(p$household_income[1], 1800)
  # an SA1 of 10 people has no shares or medians
  expect_true(all(is.na(unlist(p[2, census_measures()]))))
})

test_that("sa1_votes_tidy classifies vote types", {
  raw <- data.frame(
    year = "2025", state_ab = "SA", div_nm = "Adelaide", ccd_id = "4100101",
    pp_id = c("0", "0", "0", "0", "6648", "32952"),
    pp_nm = c("Absent", "Postal", "Pre-Poll", "Provisional", "Adelaide", "Adelaide ADELAIDE PPVC"),
    votes = c("10", "20", "5", "0", "3", "58")
  )
  v <- sa1_votes_tidy(raw)
  expect_equal(v$vote_type, c("absent", "postal", "declaration pre-poll", "ordinary", "pre-poll"))
  expect_equal(nrow(v), 5)
  names(raw)[names(raw) == "ccd_id"] <- "SA1_id"
  expect_equal(sa1_votes_tidy(raw)$sa1_7[1], "4100101")
})

test_that("sc_catchments weights SA1s by votes", {
  votes <- data.frame(
    year = 2025, state = "VIC", division = "Wills",
    sa1_7 = c("2100101", "2100102", "2100101", "2100103"),
    polling_place_id = c(1L, 1L, 2L, 0L), polling_place = c("A", "A", "B", "Postal"),
    vote_type = c("ordinary", "ordinary", "ordinary", "postal"),
    votes = c(300, 100, 50, 50)
  )
  census <- data.frame(sa1_7 = c("2100101", "2100102", "2100103"),
                       degree = c(50, 10, NA), renting = c(20, 40, 30))
  b <- sc_catchments(votes, census)
  expect_equal(nrow(b), 2)
  expect_equal(b$degree[b$polling_place == "A"], 40)
  expect_equal(b$renting[b$polling_place == "A"], 25)
  expect_equal(b$matched, c(100, 100))
  d <- sc_catchments(votes, census, by = "division")
  expect_equal(d$voters, 500)
  expect_equal(d$degree, (300 * 50 + 100 * 10 + 50 * 50) / 450)
  expect_equal(d$renting, (350 * 20 + 100 * 40 + 50 * 30) / 500)
})

test_that("sc_catchments warns when most SA1s are missing", {
  votes <- data.frame(sa1_7 = c("1", "2"), polling_place_id = 1L, division = "X",
                      votes = c(10, 90))
  census <- data.frame(sa1_7 = "1", degree = 50)
  expect_warning(sc_catchments(votes, census), "10%")
})

test_that("bundled census data hang together", {
  expect_equal(nrow(division_census), 150)
  fp <- booth_census[grep("^fp_", names(booth_census))]
  expect_true(all(abs(rowSums(fp) - 100) < 0.1))
  expect_true(all(booth_census$matched > 75))
  expect_true(cor(booth_census$degree, booth_census$fp_grn) > 0.3)
})

test_that("sc_clear_cache removes only scrutineer's downloads", {
  dir <- file.path(tempdir(), "sc-cache-test")
  dir.create(dir, showWarnings = FALSE)
  on.exit(unlink(dir, recursive = TRUE))
  ours <- c("2021_GCP_SA1_for_ACT_short-header.zip",
            "2025-federal-election-votes-sa1-nat.zip",
            "2022-federal-election-votes-sa1.csv.part",
            "polling-place-by-sa1s-2019.csv")
  file.create(file.path(dir, c(ours, "keep-me.csv")))
  op <- options(scrutineer.cache_dir = dir)
  on.exit(options(op), add = TRUE)
  expect_message(gone <- sc_clear_cache(), "Removed 4 cached files")
  expect_setequal(basename(gone), ours)
  expect_equal(list.files(dir), "keep-me.csv")
})

test_that("sc_catchments rejects empty votes", {
  votes <- data.frame(sa1_7 = character(), polling_place_id = integer(),
                      division = character(), votes = numeric())
  census <- data.frame(sa1_7 = "1", degree = 1)
  expect_error(sc_catchments(votes, census), "no votes")
})

test_that("2016 profiles carry only the 7-digit code", {
  tab <- census_tables()
  tab <- lapply(tab, function(d) { d$id <- c("1100701", "2100101")[match(d$id, c("10102100701", "20101100101"))]; d })
  p <- census_profile(tab, seven = TRUE)
  expect_true(all(is.na(p$sa1)))
  expect_equal(p$sa1_7, c("1100701", "2100101"))
  expect_equal(p$state, c("NSW", "VIC"))
  expect_equal(p$degree[1], 30)
})

test_that("census_spec maps 2016 tables and rejects other years", {
  s16 <- census_spec(2016)
  expect_equal(unname(s16$tables[c("G37", "G43")]), c("G33", "G40"))
  expect_equal(s16$rename[["Lang_spoken_home_Oth_Lang_P"]], "Lang_used_home_Oth_Lang_P")
  expect_equal(census_spec("2021")$id, "SA1_CODE_2021")
  expect_error(census_spec(2011), "2016 or 2021")
  expect_error(sc_census("ACT", 2026), "2016 or 2021")
})

test_that("the AEC's three layouts of votes by SA1 are read alike", {
  for (y in c(2019, 2022, 2025)) {
    raw <- utils::read.csv(test_path("fixtures", paste0("sa1-", y, ".csv")),
                           colClasses = "character", na.strings = character())
    v <- sa1_votes_tidy(raw)
    expect_equal(sum(v$votes), sum(as.numeric(raw$votes)))
    expect_equal(unique(v$division), "Bass")
    expect_equal(unique(v$state), "TAS")
    expect_equal(unique(v$year), y)
    expect_true(all(nchar(v$sa1_7) == 7))
    expect_true(all(c("absent", "postal", "ordinary", "pre-poll") %in% v$vote_type))
  }
})
