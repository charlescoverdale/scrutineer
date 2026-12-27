# On 2026-12-24 the AEC redirected every results file to its home page, which
# downloads without an error.
file_url <- function(path) {
  path <- normalizePath(path, winslash = "/")
  paste0(if (startsWith(path, "/")) "file://" else "file:///", path)
}

test_that("a web page in place of a data file is an error and is not cached", {
  cdir <- tempfile("scrutineer-cache-")
  op <- options(scrutineer.cache_dir = cdir)
  on.exit({ options(op); unlink(cdir, recursive = TRUE) })
  src <- tempfile(fileext = ".html")
  writeBin(c(as.raw(c(0xef, 0xbb, 0xbf)), charToRaw("<!DOCTYPE html>\n")), src)
  expect_error(suppressMessages(cache_download(file_url(src), "x.csv")),
               "web page instead of x.csv")
  expect_length(list.files(cdir), 0)
})

test_that("a cached web page is downloaded again and a cached CSV is kept", {
  cdir <- tempfile("scrutineer-cache-")
  dir.create(cdir)
  op <- options(scrutineer.cache_dir = cdir)
  on.exit({ options(op); unlink(cdir, recursive = TRUE) })
  src <- tempfile(fileext = ".csv")
  writeLines(c("meta", "a", "new"), src)
  path <- file.path(cdir, "x.csv")
  writeLines("<html></html>", path)
  suppressMessages(cache_download(file_url(src), "x.csv"))
  expect_equal(readLines(path), c("meta", "a", "new"))
  writeLines(c("meta", "a", "kept"), path)
  expect_silent(cache_download(file_url(src), "x.csv"))
  expect_equal(readLines(path), c("meta", "a", "kept"))
})

test_that("a compressed web page is recognised", {
  gz <- tempfile()
  con <- gzfile(gz, "wb")
  writeLines("<!DOCTYPE html><html></html>", con)
  close(con)
  expect_true(is_web_page(gz))
  con <- gzfile(gz, "wb")
  writeLines("year,votes", con)
  close(con)
  expect_false(is_web_page(gz))
})

test_that("the AEC address can be changed and is checked", {
  op <- options(scrutineer.aec_url = NULL)
  on.exit(options(op))
  expect_equal(aec_url(), "https://results.aec.gov.au")
  options(scrutineer.aec_url = "https://example.org/copy/")
  expect_equal(aec_url(), "https://example.org/copy")
  options(scrutineer.aec_url = "results")
  expect_error(aec_url(), "https://")
})
