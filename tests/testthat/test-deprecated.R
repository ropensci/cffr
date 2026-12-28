test_that("cff_extract_to_bibtex delegates with a deprecation warning", {
  a_cff <- cff_create("cffr")

  current <- as_bibentry(a_cff)
  expect_snapshot(old1 <- cff_extract_to_bibtex(a_cff))

  expect_identical(current, old1)
})

test_that("cff_to_bibtex delegates with a deprecation warning", {
  a_cff <- cff_create("cffr")

  current <- as_bibentry(a_cff)
  expect_snapshot(old1 <- cff_to_bibtex(a_cff))

  expect_identical(current, old1)
})

test_that("deprecated BibTeX converters forward what", {
  withr::local_options(lifecycle_verbosity = "quiet")
  path <- system.file("examples/CITATION_complete.cff", package = "cffr")
  a_cff <- cff_read(path)
  expected <- as_bibentry(a_cff, what = "references")

  expect_false(identical(expected, as_bibentry(a_cff)))
  expect_identical(cff_extract_to_bibtex(a_cff, "references"), expected)
  expect_identical(cff_to_bibtex(a_cff, "references"), expected)
})

test_that("cff_from_bibtex delegates with a deprecation warning", {
  # From file
  x2 <- system.file("examples/example.bib", package = "cffr")
  expect_snapshot(ffile <- cff_from_bibtex(x2))
  expect_identical(ffile, cff_read_bib(x2))

  # From lines
  x <- "@book{einstein1921,
          title        = {Relativity: The Special and the General Theory},
          author       = {Einstein, Albert},
          year         = 1920,
          publisher    = {Henry Holt and Company},
          address      = {London, United Kingdom},
          isbn         = 9781587340925
      }"

  expect_snapshot(flines <- cff_from_bibtex(x))
  expect_identical(flines, cff_read_bib_text(x))
})

test_that("write_bib delegates with a deprecation warning", {
  bib <- bibentry("Misc", title = "My title", author = "Fran Pérez")

  tmp <- withr::local_tempfile(fileext = ".bib")
  expect_snapshot(write_bib(bib, tmp, verbose = FALSE))

  expect_snapshot(cat(readLines(tmp), sep = "\n"))
})

test_that("write_citation delegates with a deprecation warning", {
  bib <- bibentry("Misc", title = "My title", author = "Fran Pérez")

  tmp <- withr::local_tempfile(pattern = "CIT_ATION")
  expect_snapshot(write_citation(bib, tmp, verbose = FALSE))

  expect_snapshot(cat(readLines(tmp), sep = "\n"))
})

test_that("cff_parse_person delegates with a deprecation warning", {
  p <- person("A", "person")
  expect_snapshot(pend <- cff_parse_person(p))

  expect_identical(pend, as_cff_person(p))
})

test_that("cff_parse_person_bibtex delegates with a deprecation warning", {
  p <- "{Elephant and Castle}"
  expect_snapshot(pend <- cff_parse_person_bibtex(p))

  expect_identical(pend, as_cff_person(p))
})


test_that("cff_parse_citation delegates with a deprecation warning", {
  p <- citation("testthat")
  expect_snapshot(pend <- cff_parse_citation(p))

  expect_identical(pend, as_cff(p))
})
