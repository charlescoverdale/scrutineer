# Independents funded by Climate 200 at the 2022 and 2025 federal elections,
# matched to their names and seats in aec_dop.
#
# Source: Climate 200's list of the candidates it supported, as archived on
# 2022-05-03 and 2025-04-30
# (web.archive.org/web/20220503080938/https://www.climate200.com.au/candidates,
#  web.archive.org/web/20250430130553/https://www.climate200.com.au/candidates),
# via the tables on the Wikipedia page "Climate 200" (read 2026-12-20).
# House candidates only. Rebekha Sharkie (Mayo) is left out because she ran
# for Centre Alliance, not as an independent. No 2019 list could be verified.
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
save(community_independents, file = "data/community_independents.rda", compress = "xz")
