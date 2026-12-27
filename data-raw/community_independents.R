# Independents supported by Climate 200 at the 2022 and 2025 federal elections,
# matched to their names and seats in aec_dop.
#
# Source: Climate 200's own list of the candidates it supported, as archived on
# election day 2022 (21 May 2022) and three days before the 2025 election
# (30 April 2025). The script reads both pages and stops if the table below does
# not match them. House candidates only. Rebekha Sharkie (Mayo), on both lists,
# is left out because she stood for Centre Alliance, not as an independent.
# Run from the package root: Rscript data-raw/community_independents.R

load("data/aec_dop.rda")

c200 <- read.csv(text = "
year,division,surname
2022,Boothby,Dyer
2022,Bradfield,Boele
2022,Calare,Hook
2022,Casey,Ferres Miles
2022,Clark,Wilkie
2022,Cowper,Heise
2022,Curtin,Chaney
2022,Flinders,O'Connor
2022,Goldstein,Daniel
2022,Grey,Habermann
2022,Hughes,Steele
2022,Indi,Haines
2022,Kooyong,Ryan
2022,Mackellar,Scamps
2022,North Sydney,Tink
2022,Page,Luke
2022,Wannon,Dyson
2022,Warringah,Steggall
2022,Wentworth,Spender
2025,Curtin,Chaney
2025,Goldstein,Daniel
2025,Indi,Haines
2025,Kooyong,Ryan
2025,Mackellar,Scamps
2025,Wentworth,Spender
2025,Clark,Wilkie
2025,Moncrieff,Arrowsmith
2025,Moore,Barton
2025,Bradfield,Boele
2025,Berowra,Brown
2025,Forrest,Chapman
2025,Sturt,Cooper
2025,Gilmore,Dezarnaulds
2025,Wannon,Dyson
2025,Casey,Ferres Miles
2025,Franklin,George
2025,Cowper,Heise
2025,Groom,Holt
2025,Calare,Hook
2025,Fremantle,Hulett
2025,Fisher,Jones
2025,Grey,Kuss
2025,Monash,Leonard
2025,Lyne,Miller
2025,Farrer,Milthorpe
2025,McPherson,Murray-Bartlett
2025,Deakin,Ness
2025,Bean,Price
2025,Riverina,Rolfe
2025,Solomon,Scott
2025,Flinders,Smith
2025,Dickson,Smith
2025,Fairfax,Wiig
", strip.white = TRUE, stringsAsFactors = FALSE)

archived <- function(stamp) {
  url <- sprintf("https://web.archive.org/web/%sid_/%s", stamp,
                 "https://www.climate200.com.au/candidates")
  file <- tempfile()
  utils::download.file(url, file, mode = "wb", quiet = TRUE)
  Sys.sleep(10)
  # The archive sends the page as it was served, compressed; gzfile() copes.
  con <- gzfile(file, encoding = "UTF-8")
  on.exit(close(con))
  x <- enc2utf8(paste(readLines(con, warn = FALSE), collapse = "\n"))
  x <- gsub("(?s)<(script|style).*?</\\1>", " ", x, perl = TRUE)
  x <- trimws(strsplit(gsub("<[^>]+>", "\n", x), "\n")[[1]])
  x <- gsub("\u2019|&#x27;|&#39;", "'", x[nzchar(x)])
  x
}
page22 <- archived("20220521025054")
i <- which(page22 == "Independent")
i <- i[page22[i + 2] == "for"]
page25 <- archived("20250430130553")
j <- which(page25 == "Visit website")
on_page <- rbind(
  data.frame(year = 2022, seat = page22[i + 3], name = page22[i - 1]),
  data.frame(year = 2025, seat = page25[j - 1], name = page25[j - 2])
)
on_page <- unique(on_page[!grepl("Senate", on_page$seat) & on_page$seat != "Mayo", ])
listed <- paste(on_page$year, on_page$seat)
stopifnot(setequal(listed, paste(c200$year, c200$division)), !anyDuplicated(listed),
          all(mapply(endsWith, on_page$name[match(paste(c200$year, c200$division), listed)],
                     c200$surname)))

first <- aec_dop[aec_dop$count == 0, ]
ind <- is.na(first$party) | first$party %in% c("IND", "NAFD")
found <- lapply(seq_len(nrow(c200)), function(i) {
  r <- c200[i, ]
  hit <- first[first$year == r$year & first$division == r$division & ind &
                 grepl(paste0(" ", toupper(r$surname), "$"), toupper(first$candidate)), ]
  if (nrow(hit) != 1) stop("No unique independent match for ", r$year, " ",
                           r$division, " ", r$surname, call. = FALSE)
  hit[, c("year", "state", "division", "candidate")]
})
community_independents <- do.call(rbind, found)
community_independents$group <- "TEAL"
community_independents <- community_independents[order(community_independents$year,
                                                       community_independents$division), ]
rownames(community_independents) <- NULL
stopifnot(!anyDuplicated(community_independents[c("year", "division")]))
print(table(community_independents$year))
save(community_independents, file = "data/community_independents.rda", compress = "xz",
     version = 2)
