test_that("get_bib_month parses valid months and rejects invalid ones", {
  x <- list(month = "1")
  expect_identical(get_bib_month(x), "jan")

  x <- list("date-published" = "2027-02-10")

  expect_identical(get_bib_month(x), "feb")
})

test_that("BibTeX year and month share the same date fallback", {
  x <- list("date-released" = "2020-03-04")
  expect_identical(get_bib_year(x), "2020")
  expect_identical(get_bib_month(x), "mar")

  x$`date-published` <- "2027-02-10"
  expect_identical(get_bib_year(x), "2027")
  expect_identical(get_bib_month(x), "feb")

  x$year <- "1999"
  x$month <- "12"
  expect_identical(get_bib_year(x), "1999")
  expect_identical(get_bib_month(x), "dec")

  expect_null(get_bib_year(list()))
  expect_null(get_bib_month(list()))
})

test_that("get_bib_month omits the month of unparseable dates", {
  x <- list("date-released" = "2020")
  expect_identical(get_bib_year(x), "2020")
  expect_null(get_bib_month(x))
})

test_that("CFF publication types map to the expected BibTeX types", {
  types <- c(
    "article",
    "book",
    "manual",
    "unpublished",
    "conference",
    "conference-paper",
    "proceedings",
    "magazine-article",
    "newspaper-article",
    "pamphlet",
    "report",
    "thesis",
    "software"
  )

  bibtypes <- vapply(
    types,
    \(type) guess_bibtype(list(type = type)),
    character(1)
  )

  expect_identical(
    unname(bibtypes),
    c(
      "article",
      "book",
      "manual",
      "unpublished",
      "inproceedings",
      "inproceedings",
      "proceedings",
      "article",
      "article",
      "booklet",
      "techreport",
      "mastersthesis",
      "misc"
    )
  )
})
