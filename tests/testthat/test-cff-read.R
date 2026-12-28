test_that("cff_read reports invalid paths and file types", {
  expect_snapshot(cff_read(c("abcde", "b")), error = TRUE)
  expect_snapshot(cff_read("abcde"), error = TRUE)

  f <- system.file("schema/schema.json", package = "cffr")
  err <- tryCatch(cff_read(f), error = function(cnd) cnd)
  expect_s3_class(err, "rlang_error")
  expect_match(
    conditionMessage(err),
    "Cannot recognize the file type of .*schema[.]json"
  )
})

test_that("cff_read rejects files named like an installed package", {
  withr::local_dir(withr::local_tempdir())
  writeLines("text", "cli")

  expect_snapshot(cff_read("cli"), error = TRUE)
})

test_that("cff_read_description accepts a package directory", {
  path <- local_mock_package(local_dir = FALSE)
  from_dir <- cff_read_description(path, gh_keywords = FALSE)
  from_file <- cff_read_description(
    file.path(path, "DESCRIPTION"),
    gh_keywords = FALSE
  )

  expect_identical(from_dir, from_file)
  expect_true(cff_validate(from_dir, verbose = FALSE))
})

test_that("cff_read_cff_citation reads and validates cff files", {
  expect_snapshot(cff_read_cff_citation("a"), error = TRUE)

  f <- system.file("examples/CITATION_complete.cff", package = "cffr")
  f1 <- cff_read(f)
  expect_true(cff_validate(f1, verbose = FALSE))
  expect_s3_class(f1, "cff", exact = TRUE)

  # With the alias
  f2 <- cff_read_cff_citation(f)
  expect_identical(f1, f2)
})

test_that("cff_read_cff_citation preserves one-item keyword sequences", {
  valid <- withr::local_tempfile(
    fileext = ".cff",
    lines = c(
      "cff-version: 1.2.0",
      "message: Cite this work",
      "title: Keyword sequence",
      "authors:",
      "  - family-names: Author",
      "keywords:",
      "  - citation",
      "references:",
      "  - type: generic",
      "    title: Referenced work",
      "    authors:",
      "      - family-names: Author",
      "    keywords:",
      "      - metadata"
    )
  )

  valid_cff <- cff_read_cff_citation(valid)
  expect_identical(valid_cff$keywords, list("citation"))
  expect_identical(valid_cff$references[[1]]$keywords, list("metadata"))
  expect_true(cff_validate(valid_cff, verbose = FALSE))

  invalid <- withr::local_tempfile(
    fileext = ".cff",
    lines = c(
      "cff-version: 1.2.0",
      "message: Cite this work",
      "title: Keyword scalar",
      "authors:",
      "  - family-names: Author",
      "keywords: citation"
    )
  )

  invalid_cff <- cff_read_cff_citation(invalid)
  expect_identical(invalid_cff$keywords, "citation")
  expect_false(cff_validate(invalid_cff, verbose = FALSE))
})

test_that("cff_read_description reads DESCRIPTION files", {
  expect_snapshot(cff_read_description("a"), error = TRUE)

  f <- system.file("examples/DESCRIPTION_no_URL", package = "cffr")

  f1 <- cff_read(f, gh_keywords = FALSE)
  expect_true(cff_validate(f1, verbose = FALSE))
  expect_s3_class(f1, "cff", exact = TRUE)

  # With the alias
  f2 <- cff_read_description(f, gh_keywords = FALSE)
  expect_identical(f1, f2)

  # Use other params
  f1_1 <- cff_read(
    f,
    gh_keywords = FALSE,
    cff_version = 3000,
    authors_roles = c("aut", "cre", "ctb")
  )

  expect_equal(f1_1$`cff-version`, "3000")

  expect_gt(length(f1_1$authors), length(f1$authors))

  f2_1 <- cff_read_description(
    f,
    gh_keywords = FALSE,
    cff_version = 3000,
    authors_roles = c("aut", "cre", "ctb")
  )

  expect_identical(f1_1, f2_1)

  field_list <- list("repository-code" = "https://github.com/ropensci/cffr")
  expect_equal(
    gh_topics_api_url(field_list),
    "https://api.github.com/repos/ropensci/cffr"
  )
})

test_that("DESCRIPTION URL helpers are deterministic", {
  issues <- c(
    "https://github.com/ropensci/cffr/issues",
    "https://gitlab.com/org/pkg/-/issues"
  )
  expect_equal(
    desc_clean_issue_url(issues),
    c("https://github.com/ropensci/cffr", "https://gitlab.com/org/pkg")
  )

  urls <- c(
    "https://pkgdown.example.org",
    "https://codeberg.org/org/pkg",
    "https://docs.example.org"
  )
  expect_equal(desc_repository_url_index(urls), 2)

  primary <- desc_primary_url(urls[-2], "https://codeberg.org/org/pkg")
  expect_equal(primary$url, "https://pkgdown.example.org")
  expect_equal(primary$remaining, "https://docs.example.org")

  fallback <- desc_primary_url(character(0), "https://github.com/org/pkg")
  expect_equal(fallback$url, "https://github.com/org/pkg")
  expect_equal(fallback$remaining, character(0))

  identifiers <- desc_url_identifiers(c(
    "https://a.example",
    "https://b.example"
  ))
  expect_equal(
    identifiers,
    list(
      list(type = "url", value = "https://a.example"),
      list(type = "url", value = "https://b.example")
    )
  )
  expect_null(desc_url_identifiers(character(0)))
  expect_equal(
    desc_gh_keywords(c("r", "metadata"), c("metadata", "citation")),
    c("r", "metadata", "citation")
  )
})

test_that("DESCRIPTION repository helpers accept fixtures", {
  basic_path <- system.file("examples/DESCRIPTION_basic", package = "cffr")

  tmp <- withr::local_tempfile(pattern = "DESCRIPTION_basic")
  file.copy(basic_path, tmp)

  pkg <- desc::desc_set("Package", "fixturepkg", file = tmp)
  avail <- data.frame(
    Package = "fixturepkg",
    Repository = "https://cloud.r-project.org/src/contrib"
  )
  repos <- c(CRAN = "https://cloud.r-project.org/")
  withr::local_options(cffr.available_packages = avail, cffr.repos = repos)

  expect_equal(
    cran_package_url("fixturepkg"),
    "https://CRAN.R-project.org/package=fixturepkg"
  )
  expect_equal(
    get_desc_repository(pkg),
    "https://CRAN.R-project.org/package=fixturepkg"
  )
  expect_equal(get_desc_doi(pkg), "10.32614/CRAN.package.fixturepkg")
})

test_that("DESCRIPTION DOI returns NULL outside CRAN", {
  basic_path <- system.file("examples/DESCRIPTION_basic", package = "cffr")

  tmp <- withr::local_tempfile(pattern = "DESCRIPTION_basic")
  file.copy(basic_path, tmp)

  pkg <- desc::desc_set("Package", "fixturepkg", file = tmp)
  avail <- data.frame(
    Package = "fixturepkg",
    Repository = "https://fixture.r-universe.dev/src/contrib"
  )
  withr::local_options(
    cffr.available_packages = avail,
    cffr.repos = c(
      fixture = "https://fixture.r-universe.dev",
      CRAN = "https://cloud.r-project.org/"
    )
  )

  expect_null(get_desc_doi(pkg))
})

test_that("GitHub topics API URL is built without network calls", {
  x <- c("repository-code" = "https://github.com/ropensci/cffr")
  expect_equal(
    gh_topics_api_url(x),
    "https://api.github.com/repos/ropensci/cffr"
  )

  withr::local_options(cffr.fetch_gh_topics = function(api_url) {
    expect_equal(api_url, "https://api.github.com/repos/ropensci/cffr")
    c("r", "citation", "r")
  })

  expect_equal(get_gh_topics(x), c("r", "citation"))
})

test_that("GitHub topics returns NULL when API has no topics", {
  x <- c("repository-code" = "https://github.com/ropensci/cffr")

  withr::local_options(cffr.fetch_gh_topics = function(...) {
    list()
  })

  expect_null(get_gh_topics(x))
})

test_that("GitHub topics returns NULL outside GitHub repositories", {
  x <- c("repository-code" = "https://gitlab.com/ropensci/cffr")

  withr::local_options(cffr.fetch_gh_topics = function(...) {
    stop("fetch_gh_topics() should not be called", call. = FALSE)
  })

  expect_null(get_gh_topics(x))
})

test_that("GitHub topics returns NULL when the API request fails", {
  x <- c("repository-code" = "https://github.com/ropensci/cffr")

  withr::local_options(cffr.fetch_gh_topics = function(...) {
    NULL
  })

  expect_null(get_gh_topics(x))
})

test_that("GitHub topics are cleaned before being used as keywords", {
  x <- c("repository-code" = "https://github.com/ropensci/cffr")

  withr::local_options(cffr.fetch_gh_topics = function(...) {
    c(" R ", "", "citation", "R")
  })

  expect_equal(get_gh_topics(x), c("R", "citation"))
})

test_that("GitHub topics can be fetched from the API response", {
  tmpfile <- withr::local_tempfile(fileext = ".json")
  downloader <- function(api_url, destfile, ...) {
    expect_equal(api_url, "https://api.github.com/repos/ropensci/cffr")
    jsonlite::write_json(list(topics = c("r", "citation")), destfile)
    0
  }

  expect_equal(
    fetch_gh_topics(
      "https://api.github.com/repos/ropensci/cffr",
      tmpfile,
      downloader
    ),
    list("r", "citation")
  )
})

test_that("GitHub topic fetching removes its temporary response", {
  tmpfile <- withr::local_tempfile(fileext = ".json")
  unlink(tmpfile)
  local_mocked_bindings(cff_tempfile = \(...) tmpfile)

  downloader <- function(api_url, destfile, ...) {
    jsonlite::write_json(list(topics = "citation"), destfile)
    0
  }

  topics <- fetch_gh_topics(
    "https://api.github.com/repos/ropensci/cffr",
    downloader = downloader
  )

  expect_identical(topics, list("citation"))
  expect_false(file.exists(tmpfile))

  cffobj <- cff_create(cff(), keys = list(keywords = topics))
  expect_true(cff_validate(cffobj, verbose = FALSE))
})

test_that("GitHub topics retry without token after authenticated fetch fails", {
  state <- new.env(parent = emptyenv())
  tmpfile <- withr::local_tempfile(fileext = ".json")
  state$calls <- 0
  downloader <- function(api_url, destfile, ...) {
    state$calls <- state$calls + 1
    if (state$calls == 1) {
      stop("authenticated fetch failed", call. = FALSE)
    }
    jsonlite::write_json(list(topics = c("r", "citation")), destfile)
    0
  }

  expect_equal(
    fetch_gh_topics(
      "https://api.github.com/repos/ropensci/cffr",
      tmpfile,
      downloader
    ),
    list("r", "citation")
  )
  expect_identical(state$calls, 2)
})

test_that("GitHub topics return NULL when all fetch attempts fail", {
  tmpfile <- withr::local_tempfile(fileext = ".json")
  downloader <- function(...) {
    stop("fetch failed", call. = FALSE)
  }

  expect_null(fetch_gh_topics(
    "https://api.github.com/repos/ropensci/cffr",
    tmpfile,
    downloader
  ))
})


test_that("cff_read_bib reads BibTeX files", {
  skip_if_not_installed("bibtex", "0.5.0")

  expect_snapshot(cff_read_bib("a"), error = TRUE)

  f <- system.file("REFERENCES.bib", package = "cffr")

  f1 <- cff_read(f)
  expect_s3_class(f1, c("cff_ref_lst", "cff"), exact = TRUE)
  expect_gt(length(f1), 1)

  # Specific
  f2 <- cff_read_bib(f)
  expect_identical(f1, f2)

  # With encodings

  f <- system.file("examples/example.bib", package = "cffr")
  f1_2 <- cff_read(f)
  expect_s3_class(f1_2, c("cff_ref_lst", "cff"), exact = TRUE)
  expect_length(f1_2, 2)

  d <- f1_2[[2]]

  expect_snapshot(d)
  f2_2 <- cff_read_bib(f)
  expect_identical(f1_2, f2_2)
})

test_that("cff_read_citation reports read failures", {
  expect_snapshot(cff_read_citation("a"), error = TRUE)

  f <- system.file("examples/CITATION_basic", package = "cffr")
  my_meta <- packageDescription("testthat")

  expect_snapshot(s <- cff_read(f, meta = "aa"))
  expect_silent(s <- cff_read(f, meta = NULL))
  expect_silent(s <- cff_read(f, meta = my_meta))

  # Now try with a file that needs meta
  f <- system.file("examples/CITATION_auto", package = "cffr")

  expect_message(s <- cff_read(f), "with the provided")
  expect_null(s)
})

test_that("cff_read reads basic CITATION files", {
  a_desc <- system.file("examples/DESCRIPTION_basic", package = "cffr")
  my_meta <- desc_to_meta(a_desc)

  path <- system.file("examples/CITATION_basic", package = "cffr")
  a_cff <- cff_read(path, my_meta)
  expect_s3_class(a_cff, c("cff_ref_lst", "cff"), exact = TRUE)
  expect_length(a_cff, 2)
})

test_that("cff_read handles CITATION files without encoding", {
  desc_path <- system.file("examples/DESCRIPTION_no_encoding", package = "cffr")
  cit_path <- system.file("examples/CITATION_basic", package = "cffr")

  my_meta <- desc_to_meta(desc_path)
  a_cff <- cff_read_citation(cit_path, my_meta)
  expect_s3_class(a_cff, c("cff_ref_lst", "cff"), exact = TRUE)
})

test_that("cff_read handles generated CITATION files", {
  # Needs an installed package
  desc_path <- system.file("examples/DESCRIPTION_rgeos", package = "cffr")
  cit_path <- system.file("examples/CITATION_auto", package = "cffr")
  my_meta <- desc_to_meta(desc_path)

  a_cff <- cff_read(cit_path, my_meta)

  expect_length(a_cff, 3)
})

test_that("cff_read handles rmarkdown CITATION files", {
  desc_path <- system.file("examples/DESCRIPTION_basic", package = "cffr")
  cit_path <- system.file("examples/CITATION_rmarkdown", package = "cffr")

  my_meta <- desc_to_meta(desc_path)
  a_cff <- cff_read(cit_path, my_meta)

  expect_length(a_cff, 3)
})

test_that("cff_safe_read_citation reads basic CITATION files", {
  desc_path <- system.file("examples/DESCRIPTION_basic", package = "cffr")
  cit_path <- system.file("examples/CITATION_basic", package = "cffr")
  a_cff <- cff_safe_read_citation(desc_path, cit_path)

  expect_s3_class(a_cff, c("cff_ref_lst", "cff"), exact = TRUE)
  expect_length(a_cff, 2)
})

test_that("cff_safe_read_citation extracts a valid first issn", {
  desc_path <- system.file("examples/DESCRIPTION_basic", package = "cffr")
  cit_path <- system.file("examples/CITATION_biascorrector", package = "cffr")

  res <- cff_safe_read_citation(desc_path, cit_path)
  cffobj <- cff_create(desc_path, keys = list("preferred-citation" = res[[1]]))

  expect_identical(res[[1]]$issn, "0020-7136")
  expect_true(cff_validate(cffobj, verbose = FALSE))
})

test_that("cff_safe_read_citation handles missing encoding", {
  desc_path <- system.file("examples/DESCRIPTION_no_encoding", package = "cffr")
  cit_path <- system.file("examples/CITATION_basic", package = "cffr")

  a_cff <- cff_safe_read_citation(desc_path, cit_path)

  expect_s3_class(a_cff, c("cff_ref_lst", "cff"), exact = TRUE)
  expect_length(a_cff, 2)
})

test_that("cff_safe_read_citation reads generated CITATION files", {
  # Needs an installed package
  desc_path <- system.file("examples/DESCRIPTION_rgeos", package = "cffr")
  cit_path <- system.file("examples/CITATION_auto", package = "cffr")
  a_cff <- cff_safe_read_citation(desc_path, cit_path)

  expect_s3_class(a_cff, c("cff_ref_lst", "cff"), exact = TRUE)
  expect_length(a_cff, 3)
})

test_that("cff_safe_read_citation reads rmarkdown CITATION files", {
  desc_path <- system.file("examples/DESCRIPTION_basic", package = "cffr")
  cit_path <- system.file("examples/CITATION_rmarkdown", package = "cffr")

  a_cff <- cff_safe_read_citation(desc_path, cit_path)

  expect_s3_class(a_cff, c("cff_ref_lst", "cff"), exact = TRUE)
  expect_length(a_cff, 3)
})

test_that("cff_safe_read_citation preserves additional DESCRIPTION fields", {
  dir <- withr::local_tempdir()
  desc_path <- file.path(dir, "DESCRIPTION")
  cit_path <- file.path(dir, "CITATION")
  basic_path <- system.file("examples/DESCRIPTION_basic", package = "cffr")
  file.copy(basic_path, desc_path)
  desc::desc_set(
    "Config/Citation-Title",
    "Title from an additional field",
    file = desc_path
  )
  writeLines(
    c(
      "bibentry(",
      "  bibtype = 'Manual',",
      "  title = meta[['Config/Citation-Title']],",
      "  author = person('Jane', 'Doe'),",
      "  year = '2024'",
      ")"
    ),
    cit_path
  )

  meta <- desc_to_meta(desc_path)
  result <- cff_safe_read_citation(desc_path, cit_path)

  expect_identical(
    unname(meta[["Config/Citation-Title"]]),
    "Title from an additional field"
  )
  expect_identical(result[[1]]$title, "Title from an additional field")
})

test_that("cff_safe_read_citation returns NULL without readable files", {
  desc_path <- system.file("x", package = "cffr")
  cit_path <- system.file("y", package = "cffr")

  expect_null(cff_safe_read_citation(desc_path, cit_path))
})

test_that("cff_read returns NULL for corrupt CITATION files", {
  tmp <- withr::local_tempfile(pattern = "CITATION")
  writeLines("I am a bad CITATION", tmp)
  expect_message(anull <- cff_read(tmp), "Cannot read")
  expect_null(anull)

  # Internal
  desc_path <- system.file("examples/DESCRIPTION_basic", package = "cffr")
  expect_silent(anull <- cff_safe_read_citation(desc_path = desc_path, tmp))

  expect_null(anull)
})

test_that("cff_read_citation returns NULL when reading fails", {
  tmp <- withr::local_tempfile(pattern = "CITATION")
  writeLines("citEntry(entry = 'Manual')", tmp)
  local_mocked_bindings(cff_read_citation_file = function(...) {
    stop("read failed", call. = FALSE)
  })

  expect_message(anull <- cff_read_citation(tmp), "Cannot read")
  expect_null(anull)
})

test_that("cff_read converts latin1 package metadata to UTF-8", {
  # Surveillance package
  desc_path <- system.file(
    "examples/DESCRIPTION_surveillance",
    package = "cffr"
  )
  cit_path <- system.file("examples/CITATION_surveillance", package = "cffr")

  expect_equal(unname(desc::desc(desc_path)$get("Encoding")), "latin1")

  # Parse citation
  bib <- cff_safe_read_citation(desc_path, cit_path)

  expect_true("UTF-8" %in% Encoding(unlist(bib)))
  expect_false("latin1" %in% Encoding(unlist(bib)))

  # Create cff
  cffobj <- cff_create(desc_path, keys = list(references = bib))

  expect_equal(cffobj$authors[[1]]$`family-names`, "Höhle")
  expect_equal(cffobj$authors[[1]]$`given-names`, "Michael")
  expect_match(cffobj$abstract, "Höhle and Paul", fixed = TRUE)
  expect_s3_class(cffobj, "cff")
  expect_snapshot(cffobj)
  expect_true(cff_validate(cffobj, verbose = FALSE))
})

test_that("DESCRIPTION reading preserves literal escapes and source bytes", {
  path <- withr::local_tempfile(fileext = "DESCRIPTION")
  text <- paste(
    "Package: encodingfixture",
    "Title: Höhle <f6>",
    "Description: Höhle and Paul <f6>.",
    "Version: 1.0",
    'Authors@R: person("Michael", "Höhle", role = "cre", email = "a@b.org")',
    "License: MIT",
    "Encoding: latin1",
    sep = "\n"
  )
  for (encoding in c("latin1", "UTF-8")) {
    bytes <- charToRaw(iconv(text, from = "UTF-8", to = encoding))
    writeBin(bytes, path)
    result <- cff_read_description(path, gh_keywords = FALSE)
    expect_equal(result$title, "encodingfixture: Höhle <f6>")
    expect_equal(result$abstract, "Höhle and Paul <f6>.")
    expect_equal(result$authors[[1]]$`family-names`, "Höhle")
    expect_identical(readBin(path, "raw", n = file.info(path)$size), bytes)
    meta <- clean_package_meta(desc_to_meta(path))
    expect_equal(meta$Title, "Höhle <f6>")
    expect_equal(meta$Encoding, "latin1")
  }
})

test_that("cff_read_citation extract first issn", {
  f <- system.file("examples/CITATION_biascorrector", package = "cffr")
  res <- cff_read_citation(f)

  expect_identical(res[[1]]$issn, "0020-7136")
})
