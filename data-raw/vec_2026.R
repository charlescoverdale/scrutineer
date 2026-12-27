# Victorian state election 2026: full distribution of preferences for all
# 88 Legislative Assembly districts, scraped from the VEC's district results
# pages and written to vignettes/articles/data/vec_2026_dop.csv for the
# "Victoria's preferences, federal votes" article.
#
# The package itself stays federal: this file is not bundled data, it feeds
# one article. Source: Victorian Electoral Commission, CC BY 4.0,
# "(c) Victorian Electoral Commission" (https://www.vec.vic.gov.au/legal).
# Read on 2026-12-20 and again on 2026-12-27, with the same result. By then the
# VEC listed all 88 districts as declared.

library(xml2)

base <- "https://www.vec.vic.gov.au"
index <- paste0(base, "/results/2026-results/district-election-page/results-by-district")
cache <- file.path(tempdir(), "vec2026")
dir.create(cache, showWarnings = FALSE)

get <- function(url, file) {
  path <- file.path(cache, file)
  if (!file.exists(path)) {
    utils::download.file(url, path, quiet = TRUE,
                         headers = c(`User-Agent` = "scrutineer (R package)"))
    Sys.sleep(0.5)
  }
  read_html(path)
}

links <- xml_attr(xml_find_all(get(index, "index.html"), "//a[@href]"), "href")
districts <- unique(grep("/results-by-district/[^/]+-District-results$", links,
                         value = TRUE, ignore.case = TRUE))
stopifnot(length(districts) == 88)

squish <- function(s) trimws(gsub("[[:space:]]+", " ", s))
num <- function(s) suppressWarnings(as.numeric(gsub(",", "", s)))

parse_dop <- function(h, division) {
  rows <- xml_find_all(xml_find_first(h, "//table"), ".//tr")
  cells <- lapply(rows, function(r) xml_find_all(r, ".//th|.//td"))
  head <- xml_text(cells[[1]])[-1]
  head <- head[-length(head)]                         # drop "Total"
  parts <- strsplit(trimws(head), "\n")
  cand <- vapply(parts, function(p) squish(p[1]), "")
  party <- vapply(parts, function(p) {
    p <- squish(p[-1]); p <- p[nzchar(p)]
    if (length(p)) p[1] else ""
  }, "")
  k <- length(cand)
  lab <- vapply(cells, function(c) squish(xml_text(c[[1]])), "")
  txt <- lapply(cells, function(c) squish(xml_text(c))[2:(k + 1)])
  fp <- which(grepl("^First preference", lab))
  tr <- which(grepl("transferred from", lab))
  tot <- which(grepl("^(Progressive|Final) [Tt]otal", lab))
  stopifnot(length(fp) == 1, length(tr) == length(tot))

  cur <- num(txt[[fp]])
  out <- list(data.frame(division = division, count = 0L, candidate = cand,
                         party = party, votes = cur, transfer = 0))
  for (i in seq_along(tr)) {
    ex <- which(txt[[tr[i]]] == "Excluded")
    stopifnot(length(ex) == 1)
    total <- num(txt[[tot[i]]]); total[is.na(total)] <- 0
    moved <- num(txt[[tr[i]]]); moved[is.na(moved)] <- 0
    moved[ex] <- -cur[ex]
    alive <- (!is.na(cur) & cur > 0) | seq_len(k) == ex
    out[[i + 1]] <- data.frame(division = division, count = i,
                               candidate = cand[alive], party = party[alive],
                               votes = total[alive], transfer = moved[alive])
    cur <- ifelse(seq_len(k) == ex, NA, total)
  }
  d <- do.call(rbind, out)
  stopifnot(diff(range(tapply(d$votes, d$count, sum))) == 0)
  d
}

dop <- lapply(districts, function(p) {
  slug <- basename(p)
  division <- gsub("-", " ", sub("-District-results$", "", slug, ignore.case = TRUE))
  page <- get(paste0(base, p), paste0(slug, ".html"))
  href <- grep("results-distribution", xml_attr(xml_find_all(page, "//a[@href]"), "href"),
               value = TRUE)[1]
  parse_dop(get(paste0(base, href), paste0(slug, "-dop.html")), division)
})
dop <- do.call(rbind, dop)

# Victorian parties onto scrutineer's federal party groups.
groups <- c(
  "Australian Labor Party" = "ALP", "Liberal" = "LIB", "The Nationals" = "NAT",
  "The Greens" = "GRN", "One Nation Victoria" = "ON",
  "Victorian Socialists" = "PROG", "Animal Justice Party" = "PROG",
  "Legalise Cannabis Victoria" = "PROG", "Socialist Alliance" = "PROG",
  "Free Palestine" = "PROG", "Climate Action Now" = "PROG",
  "Australian Democrats" = "PROG",
  "Family First" = "RIGHT", "Libertarian (formerly Liberal Democrats)" = "RIGHT",
  "Labour DLP" = "RIGHT", "Citizens Party" = "RIGHT",
  "Shooters, Fishers and Farmers Party Victoria" = "RIGHT",
  "Safety Victoria \u2013 Violent Crime Prevention" = "RIGHT",
  "The West Party" = "OTH", "The Republican" = "OTH",
  "I'm Voting to Avoid the Fine" = "OTH"
)
dop$group <- ifelse(dop$party == "", "IND", unname(groups[dop$party]))
if (anyNA(dop$group)) {
  stop("Unmapped VEC parties: ", paste(unique(dop$party[is.na(dop$group)]), collapse = ", "))
}
dop$year <- 2026L
dop$state <- "VIC"
dop <- dop[, c("year", "state", "division", "count", "candidate", "party",
               "group", "votes", "transfer")]

stopifnot(length(unique(dop$division)) == 88)
dir.create("vignettes/articles/data", showWarnings = FALSE, recursive = TRUE)
utils::write.csv(dop, "vignettes/articles/data/vec_2026_dop.csv", row.names = FALSE)
