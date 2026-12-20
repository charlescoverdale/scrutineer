# Knit the showcase articles. Run from the package root:
#   Rscript vignettes/precompute.R
# Each vignettes/articles/*.Rmd.orig is knitted into the matching .Rmd, with
# figures in vignettes/articles/figures/. Commit both. Needs ragg and the Lato
# font locally; readers need neither.

if (!file.exists("DESCRIPTION")) stop("Run from the package root.")
pkgload::load_all(quiet = TRUE)

for (orig in list.files("vignettes/articles", pattern = "\\.Rmd\\.orig$",
                        full.names = TRUE)) {
  out <- sub("\\.orig$", "", basename(orig))
  message("Knitting ", orig)
  withr::with_dir(dirname(orig), knitr::knit(basename(orig), output = out, quiet = TRUE))
}

# The README shows two of the article charts; keep its copies current.
file.copy("vignettes/articles/figures/margins-hero-1.png",
          "man/figures/README-margins.png", overwrite = TRUE)
file.copy("vignettes/articles/figures/census-hero-1.png",
          "man/figures/README-census.png", overwrite = TRUE)
