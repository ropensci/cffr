test_that("cff_write writes and validates basic cff files", {
  desc_file <- system.file("examples/DESCRIPTION_basic", package = "cffr")
  desc_file <- cff_create(desc_file)
  expect_s3_class(desc_file, "cff")
  tmp <- file.path(withr::local_tempdir(), "basic.cff")
  expect_message(cff_write(desc_file, outfile = tmp, validate = FALSE))
  expect_silent(cff_write(desc_file, outfile = tmp, verbose = FALSE))
  expect_true(file.exists(tmp))

  # Validate from file
  expect_true(cff_validate(tmp, verbose = FALSE))
  expect_snapshot_file(tmp)
})

test_that("cff_write_file closes its file connection", {
  tmp <- withr::local_tempfile(fileext = ".cff")
  # Discard connections left by other code.
  invisible(gc())
  before <- length(getAllConnections())
  cff_write_file(cff(), tmp, encoding = "UTF-8", verbose = FALSE)

  expect_length(getAllConnections(), before)
  expect_true(cff_validate(tmp, verbose = FALSE))
})

test_that("cff_write creates missing output directories", {
  desc_file <- system.file("examples/DESCRIPTION_basic", package = "cffr")
  desc_file <- cff_create(desc_file)
  expect_s3_class(desc_file, "cff")
  root <- withr::local_tempdir(pattern = "cff-write-")
  tmp <- file.path(root, "recursive", "new-folder.cff")
  cff_write(desc_file, outfile = tmp, validate = FALSE, verbose = FALSE)

  expect_true(dir.exists(file.path(root, "recursive")))
  expect_true(file.exists(tmp))

  # Validate from file
  expect_true(cff_validate(tmp, verbose = FALSE))
  expect_snapshot_file(tmp)
})

test_that("cff_write handles metadata without encoding", {
  desc_file <- system.file("examples/DESCRIPTION_no_encoding", package = "cffr")
  desc_file <- cff_create(desc_file)
  expect_s3_class(desc_file, "cff")
  tmp <- file.path(withr::local_tempdir(), "noencoding.cff")
  cff_write(desc_file, outfile = tmp, validate = FALSE, verbose = FALSE)

  expect_true(file.exists(tmp))

  # Validate from file
  expect_true(cff_validate(tmp, verbose = FALSE))
  expect_snapshot_file(tmp)
})

test_that("cff_write adds and validates new keys", {
  desc_file <- system.file("examples/DESCRIPTION_basic", package = "cffr")
  desc_file <- cff_create(desc_file)
  expect_s3_class(desc_file, "cff")
  tmp <- file.path(withr::local_tempdir(), "newkeys.cff")

  # Add additional keys
  newkeys <- list(
    message = "This overwrites fields",
    abstract = "New abstract",
    keywords = c("A", "new", "list", "of", "keywords"),
    authors = as_cff_person(person(
      "Don",
      "Nadie",
      comment = c(website = "error")
    )),
    "date-released" = "1900-01-01",
    "error" = "This is an error"
  )
  expect_message(
    s <- cff_write(
      desc_file,
      keys = newkeys,
      outfile = tmp,
      validate = FALSE,
      verbose = FALSE
    ),
    "error: No match"
  )
  expect_snapshot(s)

  expect_true(file.exists(tmp))

  # Validate from file
  expect_true(cff_validate(tmp, verbose = FALSE))
  expect_snapshot_file(tmp)
})

test_that("cff_write appends author keys", {
  desc_file <- system.file("examples/DESCRIPTION_basic", package = "cffr")
  desc_file <- cff_create(desc_file)
  expect_snapshot(desc_file)

  expect_s3_class(desc_file, "cff")

  old_aut <- desc_file$authors

  # It should be a list
  new_aut <- append(
    old_aut,
    as_cff_person(person(
      "New",
      "author",
      comment = c(
        "error" = 123,
        website = "https://stackoverflow.com/",
        country = "IT"
      )
    ))
  )

  tmp <- file.path(withr::local_tempdir(), "appendkeys.cff")
  s <- cff_write(
    desc_file,
    outfile = tmp,
    keys = list("authors" = new_aut),
    verbose = FALSE
  )

  expect_snapshot(s)

  expect_true(cff_validate(tmp, verbose = FALSE))
  expect_snapshot_file(tmp)
})

test_that("cff_write adds the cff extension", {
  cffobj <- cff()
  cffobj <- cff_modify(cffobj, authors = as_cff_person("Diego Pérez"))
  tmp <- file.path(withr::local_tempdir(), "fix-extension")
  expect_silent(cff_write(cffobj, tmp, verbose = FALSE))

  expect_false(file.exists(tmp))
  expect_true(file.exists(paste0(tmp, ".cff")))
  expect_true(cff_validate(paste0(tmp, ".cff"), verbose = FALSE))
  expect_snapshot_file(paste0(tmp, ".cff"))
})

test_that("cff_write preserves UTF-8 output", {
  cffobj <- cff()
  cffobj <- cff_modify(cffobj, authors = as_cff_person("Diego Pérez"))
  tmp <- file.path(withr::local_tempdir(), "utf8.cff")
  expect_silent(cff_write(cffobj, tmp, verbose = FALSE))

  expect_true(file.exists(tmp))
  expect_true(cff_validate(tmp, verbose = FALSE))
  expect_snapshot_file(tmp)
})

test_that("cff_write transliterates output to other encodings", {
  skip_on_os("mac")
  cffobj <- cff()
  cffobj <- cff_modify(cffobj, authors = as_cff_person("Diego Pérez"))
  tmp <- file.path(withr::local_tempdir(), "asci-trans.cff")
  expect_silent(cff_write(
    cffobj,
    tmp,
    verbose = FALSE,
    encoding = "ASCII//TRANSLIT"
  ))

  expect_true(file.exists(tmp))
  expect_true(cff_validate(tmp, verbose = FALSE))
  expect_snapshot_file(tmp)
})

test_that("cff_write updates .Rbuildignore idempotently", {
  new_dir <- withr::local_tempdir(pattern = "rbuildignore-")
  withr::local_dir(new_dir)

  outfile <- "CITATION.cff"
  current_dir <- getwd()

  expect_silent(cff_update_rbuildignore(cff(), outfile, verbose = TRUE))
  expect_false(file.exists(".Rbuildignore"))

  expect_silent(cff_update_rbuildignore("not-the-current-dir", outfile, TRUE))
  expect_false(file.exists(".Rbuildignore"))

  expect_silent(cff_update_rbuildignore(current_dir, outfile, verbose = TRUE))
  expect_false(file.exists(".Rbuildignore"))

  writeLines(c("^foo$", "^CITATION\\.cff$"), ".Rbuildignore")
  expect_silent(cff_update_rbuildignore(current_dir, outfile, verbose = TRUE))
  expect_identical(readLines(".Rbuildignore"), c("^foo$", "^CITATION\\.cff$"))

  writeLines(c("^foo$", "^foo$"), ".Rbuildignore")
  expect_silent(cff_update_rbuildignore(current_dir, outfile, verbose = FALSE))
  expect_identical(readLines(".Rbuildignore"), c("^foo$", "^CITATION\\.cff$"))

  writeLines("^bar$", ".Rbuildignore")
  expect_message(
    cff_update_rbuildignore(current_dir, outfile, verbose = TRUE),
    "Adding"
  )
  expect_identical(readLines(".Rbuildignore"), c("^bar$", "^CITATION\\.cff$"))
})


test_that("cff_write creates CITATION.cff in a mock package", {
  skip_on_cran()

  local_mock_package(description = "DESCRIPTION_many_urls", rbuildignore = TRUE)

  expect_silent(cff_write(verbose = FALSE))
  expect_true(file.exists("CITATION.cff"))
  expect_true(cff_validate("CITATION.cff", verbose = FALSE))
  expect_false(file.exists("inst/CITATION"))

  ignore <- readLines(".Rbuildignore")
  expect_true("^CITATION\\.cff$" %in% ignore)
})

test_that("cff_write creates and updates inst/CITATION in a mock package", {
  skip_on_cran()

  local_mock_package(description = "DESCRIPTION_many_urls")

  expect_silent(cff_write(verbose = FALSE, r_citation = TRUE))
  expect_true(file.exists("inst/CITATION"))

  auto_cit1 <- utils::readCitationFile(
    "inst/CITATION",
    meta = list(Encoding = "UTF-8")
  )

  expect_output(
    cff_write(verbose = TRUE, r_citation = TRUE),
    "Updating\\s+'inst/CITATION'"
  )
  expect_length(list.files("inst"), 1)

  auto_cit2 <- utils::readCitationFile(
    "inst/CITATION",
    meta = list(Encoding = "UTF-8")
  )

  expect_identical(auto_cit1, auto_cit2)

  d <- desc::desc("DESCRIPTION")
  expect_message(d$bump_version("major"))
  d$write("DESCRIPTION")

  cff_write(verbose = FALSE, r_citation = TRUE)

  auto_cit3 <- utils::readCitationFile(
    "inst/CITATION",
    meta = list(Encoding = "UTF-8")
  )

  expect_false(identical(auto_cit1, auto_cit3))

  rvers <- getRversion()
  skip_if(rvers < "4.6.0", "Snapshots require R >= 4.6.0")

  expect_snapshot(auto_cit1)
  expect_snapshot(auto_cit3)
})

test_that("cff_write replaces inst/CITATION without reading the old file", {
  local_mock_package()
  original <- local_mock_r_citation()

  res <- cff_write(r_citation = TRUE, verbose = FALSE)

  expect_true(cff_validate(res, verbose = FALSE))
  expect_null(res$`preferred-citation`)
  expect_false(identical(readLines("inst/CITATION"), original))
  expect_identical(list.files("inst"), "CITATION")
})

test_that("cff_write restores inst/CITATION when cff_create fails", {
  local_mock_package()
  original <- local_mock_r_citation()

  expect_snapshot(
    cff_write(keys = list("unnamed"), r_citation = TRUE, verbose = FALSE),
    error = TRUE
  )

  expect_identical(readLines("inst/CITATION"), original)
  expect_false(file.exists("CITATION.cff"))
})

test_that("cff_write restores inst/CITATION over a partial replacement", {
  local_mock_package()
  original <- local_mock_r_citation()
  local_mocked_bindings(cff_write_citation = function(x, file, ...) {
    writeLines("partial", file)
    stop("Cannot write the citation.", call. = FALSE)
  })

  expect_snapshot(cff_write(r_citation = TRUE, verbose = FALSE), error = TRUE)

  expect_identical(readLines("inst/CITATION"), original)
  expect_true(cff_validate("CITATION.cff", verbose = FALSE))
})

test_that("cff_write keeps inst/CITATION when it cannot be set aside", {
  local_mock_package()
  original <- local_mock_r_citation()
  local_mocked_bindings(cff_copy_backup = function(from, to) FALSE)

  expect_snapshot(cff_write(r_citation = TRUE, verbose = FALSE), error = TRUE)

  expect_identical(readLines("inst/CITATION"), original)
})

test_that("cff_write_citation creates inst/CITATION in a mock package", {
  skip_on_cran()

  local_mock_package()

  cit <- utils::readCitationFile(
    system.file("examples/CITATION_basic", package = "cffr"),
    meta = list(Encoding = "UTF-8")
  )

  expect_silent(cff_write_citation(cit, "./inst/CITATION", verbose = FALSE))
  expect_true(file.exists("./inst/CITATION"))

  written <- utils::readCitationFile(
    "./inst/CITATION",
    meta = list(Encoding = "UTF-8")
  )
  expect_identical(written, cit)
})
