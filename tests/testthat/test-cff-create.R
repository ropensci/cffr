test_that("cff_create errors when DESCRIPTION does not exist", {
  expect_snapshot(cff_create("DESCRIPTION_not_exists"), error = TRUE)
})

test_that("cff_create reads installed packages", {
  skip_on_cran()
  skip_if_not_installed("jsonlite")
  skip_if_not_installed("yaml")

  expect_silent(cff_create("jsonlite"))
  expect_silent(cff_create("yaml"))
})

test_that("cff_create reads the package in the working directory", {
  skip_on_cran()

  local_mock_package()

  a_cff <- cff_create()

  expect_true(cff_validate(a_cff, verbose = FALSE))

  expect_snapshot(a_cff)
})

test_that("cff_create optionally extracts package dependencies", {
  skip_if_not_installed("jsonlite")

  yes <- cff_create("jsonlite")
  no <- cff_create("jsonlite", dependencies = FALSE)

  expect_gt(length(yes$references), length(no$references))
})

test_that("cff_create reports unsupported input sources", {
  df <- data.frame(x = 1, b = "c")
  expect_snapshot(cff_create(df), error = TRUE)
  l <- list(a = 1, b = 3)
  expect_snapshot(cff_create(l), error = TRUE)

  expect_snapshot(cff_create("uanuanua"), error = TRUE)
})

test_that("cff_create suggests cff_read for BibTeX files", {
  expect_snapshot(cff_create("references.bib"), error = TRUE)
})

test_that("cff_create produces valid cff from all DESCRIPTION fixtures", {
  allfiles <- list.files(
    system.file("examples", package = "cffr"),
    pattern = "^DESC",
    full.names = TRUE
  )

  for (file in allfiles) {
    fixture <- basename(file)
    cffobj <- cff_create(file, gh_keywords = FALSE)
    # Check that no preferred citation is created
    expect_null(cffobj$`preferred-citation`, info = fixture)

    expect_true(cff_validate(cffobj, verbose = FALSE), info = fixture)
  }
})

test_that("cff_create does not generate preferred citations automatically", {
  rgeos <- system.file("examples/DESCRIPTION_rgeos", package = "cffr")

  expect_snapshot(cff_create(
    rgeos,
    gh_keywords = FALSE,
    keys = list(references = NULL)
  ))

  basicdate <- system.file("examples/DESCRIPTION_basicdate", package = "cffr")
  expect_snapshot(cff_create(
    basicdate,
    gh_keywords = FALSE,
    keys = list(references = NULL)
  ))
})

test_that("cff_create fuzzy-matches additional keys", {
  newobject <- cff_create(cff())
  newkeys <- list(
    "url" = "https://ropensci.org/",
    "version" = "0.0.1",
    "repository" = "https://github.com/user/repo",
    # If the field is already present, it would be overridden
    tittle = "Modifying a 'cff' object"
  )
  expect_message(
    modobject <- cff_create(newobject, keys = newkeys),
    "tittle: title"
  )
  expect_snapshot(print_snapshot("Fuzzy match on cff_create", modobject))
})

test_that("package names and DESCRIPTION paths produce equivalent cff", {
  skip_on_cran()
  call1 <- cff_create("jsonlite")
  call2 <- cff_create(system.file("DESCRIPTION", package = "jsonlite"))

  expect_identical(call1, call2)
})

# Additional authors ----

test_that("cff_create includes default author roles", {
  p <- system.file("examples/DESCRIPTION_no_URL", package = "cffr")

  cf <- cff_create(p, dependencies = FALSE)

  # Same as
  cf2 <- cff_create(p, authors_roles = c("aut", "cre"), dependencies = FALSE)
  expect_identical(cf, cf2)
})

test_that("cff_create accepts additional author roles", {
  p <- system.file("examples/DESCRIPTION_no_URL", package = "cffr")

  cf <- cff_create(p, dependencies = FALSE)
  cf2 <- cff_create(
    p,
    authors_roles = c("aut", "cre", "ctb"),
    dependencies = FALSE
  )

  expect_gt(length(cf2$authors), length(cf$authors))
  expect_true(cff_validate(cf2, verbose = FALSE))
})

test_that("cff_write includes default author roles", {
  p <- system.file("examples/DESCRIPTION_no_URL", package = "cffr")

  cf <- cff_create(p, dependencies = FALSE)

  # Same as
  tmp <- withr::local_tempfile(fileext = ".cff")
  cf2 <- cff_write(
    p,
    authors_roles = c("aut", "cre"),
    dependencies = FALSE,
    outfile = tmp,
    verbose = FALSE,
    validate = FALSE
  )

  expect_identical(cf, cf2)
})

test_that("cff_write accepts additional author roles", {
  p <- system.file("examples/DESCRIPTION_no_URL", package = "cffr")

  cf_def <- cff_create(p)
  cf <- cff_create(p, authors_roles = "ctb")

  expect_gt(length(cf$authors), length(cf_def$authors))

  # Same as
  tmp <- withr::local_tempfile(fileext = ".cff")
  expect_message(
    cf2 <- cff_write(p, authors_roles = "ctb", outfile = tmp, validate = FALSE),
    "generated"
  )

  expect_identical(cf, cf2)
})

# Check DESCRIPTION ----
test_that("cff_create normalizes DESCRIPTION dates", {
  desc_path <- system.file("examples/DESCRIPTION_rgeos", package = "cffr")

  a_cff <- cff_create(
    desc_path,
    gh_keywords = FALSE,
    keys = list(references = NULL)
  )

  expect_false(is.null(a_cff$`date-released`))

  expect_s3_class(a_cff, "cff")
  expect_snapshot(a_cff)
  expect_true(cff_validate(a_cff, verbose = FALSE))
})

test_that("cff_create normalizes alternate date formats", {
  desc_path <- system.file("examples/DESCRIPTION_basicdate", package = "cffr")

  a_cff <- cff_create(
    desc_path,
    gh_keywords = FALSE,
    keys = list(references = NULL)
  )

  expect_false(is.null(a_cff$`date-released`))

  expect_s3_class(a_cff, "cff")
  expect_snapshot(a_cff)
  expect_true(cff_validate(a_cff, verbose = FALSE))
})


test_that("cff_create omits dates absent from DESCRIPTION", {
  desc_path <- system.file("examples/DESCRIPTION_basic", package = "cffr")

  a_cff <- cff_create(desc_path, keys = list(references = NULL))

  expect_null(a_cff$`date-released`)

  expect_s3_class(a_cff, "cff")
  expect_true(cff_validate(a_cff, verbose = FALSE))
})

test_that("cff_create classifies multiple DESCRIPTION URLs", {
  desc_path <- system.file("examples/DESCRIPTION_many_urls", package = "cffr")

  a_cff <- cff_create(
    desc_path,
    gh_keywords = FALSE,
    keys = list(references = NULL)
  )

  expect_length(a_cff$`repository-code`, 1)
  expect_length(a_cff$url, 1)
  expect_length(a_cff$identifiers, 3)
  expect_s3_class(a_cff, "cff")
  expect_snapshot(a_cff)
  expect_true(cff_validate(a_cff, verbose = FALSE))
})


test_that("cff_create recognizes GitLab repositories", {
  desc_path <- system.file("examples/DESCRIPTION_gitlab", package = "cffr")

  a_cff <- cff_create(desc_path, keys = list(references = NULL))

  expect_length(a_cff$`repository-code`, 1)
  expect_length(a_cff$url, 1)
  expect_length(a_cff$identifiers, 0)
  expect_s3_class(a_cff, "cff")

  rvers <- getRversion()
  skip_if(rvers < "4.6.0", "Snapshots require R >= 4.6.0")
  expect_snapshot(a_cff)
  expect_true(cff_validate(a_cff, verbose = FALSE))
})

test_that("cff_create parses multiple DESCRIPTION persons", {
  desc_path <- system.file(
    "examples/DESCRIPTION_many_persons",
    package = "cffr"
  )

  a_cff <- cff_create(
    desc_path,
    gh_keywords = FALSE,
    keys = list(references = NULL)
  )

  expect_length(a_cff$authors, 4)

  authors <- unlist(a_cff$authors)

  expect_length(grep("erro", authors, fixed = TRUE), 0)

  expect_s3_class(a_cff, "cff")
  expect_snapshot(a_cff)
  expect_true(cff_validate(a_cff, verbose = FALSE))
})


test_that("cff_create ignores malformed DESCRIPTION URLs", {
  skip_on_cran()

  rvers <- getRversion()
  skip_if(rvers < "4.6.0", "Snapshots require R >= 4.6.0")

  desc_path <- system.file("examples/DESCRIPTION_wrong_urls", package = "cffr")

  a_cff <- cff_create(
    desc_path,
    gh_keywords = FALSE,
    keys = list(references = NULL)
  )

  expect_null(a_cff$`repository-code`)
  expect_length(a_cff$url, 1)
  expect_length(a_cff$identifiers, 2)

  expect_s3_class(a_cff, "cff")
  expect_snapshot(a_cff)
  expect_true(cff_validate(a_cff, verbose = FALSE))
})


test_that("cff_create handles multiple maintainers", {
  desc_path <- system.file(
    "examples/DESCRIPTION_twomaintainers",
    package = "cffr"
  )

  a_cff <- cff_create(
    desc_path,
    gh_keywords = FALSE,
    keys = list(references = NULL)
  )

  expect_length(a_cff$authors, 3)
  expect_length(a_cff$contact, 2)

  expect_s3_class(a_cff, "cff")

  rvers <- getRversion()
  skip_if(rvers < "4.6.0", "Snapshots require R >= 4.6.0")
  expect_snapshot(a_cff)
  expect_true(cff_validate(a_cff, verbose = FALSE))
})

test_that("cff_create recognizes R-universe repositories", {
  desc_path <- system.file("examples/DESCRIPTION_r_universe", package = "cffr")

  a_cff <- cff_create(
    desc_path,
    gh_keywords = FALSE,
    keys = list(references = NULL)
  )

  expect_length(a_cff$repository, 1)

  expect_s3_class(a_cff, "cff")
  expect_true(cff_validate(a_cff, verbose = FALSE))

  rvers <- getRversion()
  skip_if(rvers < "4.6.0", "Snapshots require R >= 4.6.0")
  expect_snapshot(a_cff)
})


test_that("cff_create recognizes Bioconductor packages", {
  desc_path <- system.file(
    "examples/DESCRIPTION_bioconductor",
    package = "cffr"
  )

  a_cff <- cff_create(
    desc_path,
    gh_keywords = FALSE,
    keys = list(references = NULL)
  )

  expect_length(a_cff$repository, 1)

  expect_s3_class(a_cff, "cff")
  expect_true(cff_validate(a_cff, verbose = FALSE))

  rvers <- getRversion()
  skip_if(rvers < "4.6.0", "Snapshots require R >= 4.6.0")

  expect_snapshot(a_cff)
})

test_that("cff_create recognizes Posit Package Manager repositories", {
  skip_on_cran()

  desc_path <- system.file(
    "examples/DESCRIPTION_posit_package_manager",
    package = "cffr"
  )

  a_cff <- cff_create(
    desc_path,
    gh_keywords = FALSE,
    keys = list(references = NULL)
  )

  expect_s3_class(a_cff, "cff")

  rvers <- getRversion()
  skip_if(rvers < "4.6.0", "Snapshots require R >= 4.6.0")
  expect_length(a_cff$repository, 1)
  expect_identical(
    a_cff$repository,
    "https://CRAN.R-project.org/package=resmush"
  )

  expect_snapshot(a_cff)
  expect_true(cff_validate(a_cff, verbose = FALSE))
})

test_that("repository helpers find packages on CRAN", {
  basic_path <- system.file("examples/DESCRIPTION_basic", package = "cffr")

  tmp <- withr::local_tempfile(pattern = "DESCRIPTION_basic")
  file.copy(basic_path, tmp)

  newfile <- desc::desc_set("Package", "ggplot2", file = tmp)
  avail <- data.frame(
    Package = "ggplot2",
    Repository = "https://cloud.r-project.org/src/contrib"
  )
  repos <- c(CRAN = "https://cloud.r-project.org/")
  withr::local_options(cffr.available_packages = avail, cffr.repos = repos)

  expect_equal(clean_str(newfile$get("Package")), "ggplot2")
  expect_equal(
    get_desc_repository(newfile),
    "https://CRAN.R-project.org/package=ggplot2"
  )
  expect_equal(get_desc_doi(newfile), "10.32614/CRAN.package.ggplot2")

  a_cff <- cff_create(tmp, gh_keywords = FALSE)
  expect_length(a_cff$repository, 1)
  expect_equal(a_cff$repository, "https://CRAN.R-project.org/package=ggplot2")

  expect_s3_class(a_cff, "cff")
  expect_snapshot(a_cff)
  expect_true(cff_validate(a_cff, verbose = FALSE))
})


test_that("repository helpers distinguish R-universe and CRAN packages", {
  newrepos <- c(
    dieghernan = "https://dieghernan.r-universe.dev",
    CRAN = "https://cloud.r-project.org"
  )
  runiverse <- data.frame(
    Package = c("tidyterra", "ggplot2"),
    Repository = c(
      "https://dieghernan.r-universe.dev/src/contrib",
      "https://cloud.r-project.org/src/contrib"
    )
  )

  expect_equal(
    search_on_repos("tidyterra", runiverse, newrepos),
    "https://dieghernan.r-universe.dev/"
  )

  expect_equal(
    search_on_repos("ggplot2", runiverse, newrepos),
    "https://CRAN.R-project.org/package=ggplot2"
  )
  expect_null(search_on_repos("not-here", runiverse, newrepos))
})


test_that("cff_create validates package keywords", {
  desc_path <- system.file("examples/DESCRIPTION_basic", package = "cffr")

  tmp <- withr::local_tempfile(pattern = "DESCRIPTION_keyword")

  file.copy(desc_path, tmp)

  cffobj <- cff_create(tmp)
  expect_null(cffobj$keywords)

  expect_true(cff_validate(cffobj, verbose = FALSE))

  # Add keywords
  desc::desc_set(
    "X-schema.org-keywords",
    "keyword1, keyword1, keyword3",
    file = tmp
  )
  cffobj2 <- cff_create(tmp)
  expect_length(cffobj2$keywords, 2)
  expect_equal(cffobj2$keywords, c("keyword1", "keyword3"))
  expect_true(cff_validate(cffobj2, verbose = FALSE))

  # Single keyword
  desc::desc_set("X-schema.org-keywords", "keyword1, keyword1", file = tmp)
  cffobj3 <- cff_create(tmp)
  expect_identical(cffobj3$keywords, list("keyword1"))
  expect_true(cff_validate(cffobj3, verbose = FALSE))

  # Single r-package keyword
  desc::desc_set("X-schema.org-keywords", "r-package", file = tmp)
  cffobj4 <- cff_create(tmp)
  expect_identical(cffobj4$keywords, list("r-package"))
  expect_true(cff_validate(cffobj4, verbose = FALSE))

  # Normalize keyword separators without changing their content
  desc::desc_set(
    "X-schema.org-keywords",
    " keyword1 , , keyword1,  keyword2 ",
    file = tmp
  )
  cffobj5 <- cff_create(tmp)
  expect_identical(cffobj5$keywords, c("keyword1", "keyword2"))
  expect_true(cff_validate(cffobj5, verbose = FALSE))

  # Omit keyword metadata when every separated value is empty
  desc::desc_set("X-schema.org-keywords", ", ,", file = tmp)
  cffobj6 <- cff_create(tmp)
  expect_null(cffobj6$keywords)
  expect_true(cff_validate(cffobj6, verbose = FALSE))
})


test_that("cff_create converts GitHub topics to keywords", {
  expect_null(desc_gh_keywords(NULL, NULL))
  expect_equal(
    desc_gh_keywords("keyword1", c("keyword1", "keyword2")),
    c("keyword1", "keyword2")
  )
})
