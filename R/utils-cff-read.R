# Functions to convert fields in the DESCRIPTION file.

#' Mapped to Description
#' @noRd
get_desc_abstract <- function(pkg) {
  abstract <- pkg$get("Description")

  abstract <- clean_str(abstract)
  abstract <- unname(abstract)

  # Convert DOI to URL.
  abstract <- gsub("<doi:", "<https://doi.org/", abstract, fixed = TRUE)

  abstract
}

#' Map all people whose roles match `authors_roles`.
#' By default, include authors ("aut") and maintainers ("cre").
#' @noRd
get_desc_authors <- function(pkg, authors_roles = c("aut", "cre")) {
  # Extract all persons.
  persons <- as.person(pkg$get_authors())

  authors <- persons[vapply(
    persons,
    function(x, r = authors_roles) {
      any(x$role %in% r)
    },
    logical(1)
  )]

  get_all_authors <- as_cff_person(authors)
  get_all_authors <- unique(get_all_authors)

  get_all_authors
}

#' Map all people with the maintainer role (`"cre"`)
#' @param pkg A `description` object.
#' @returns A `cff_pers_lst` object, or `NULL` when there are no maintainers.
#' @noRd
get_desc_contacts <- function(pkg) {
  persons <- as.person(pkg$get_authors())

  # Extract creators only.
  contact <- persons[vapply(
    persons,
    function(x) {
      "cre" %in% x$role
    },
    logical(1)
  )]

  get_all_contacts <- as_cff_person(contact)
  get_all_contacts <- unique(get_all_contacts)
  get_all_contacts
}

#' Mapped to Date, Date/Publication or Packaged
#' @noRd
get_desc_date_released <- function(pkg) {
  # See https://cran.r-project.org/doc/manuals/R-exts.html#The-DESCRIPTION-file
  date1 <- pkg$get("Date")
  # This is for CRAN/Bioconductor packages.
  date2 <- pkg$get("Date/Publication")
  # R-universe.
  date3 <- pkg$get("Packaged")
  # Work with vector.
  alldates <- unname(c(date1, date2, date3))
  clean_dates <- lapply(alldates, function(x) {
    if (is.na(x) || is.null(x) || !is.character(x)) {
      return(NULL)
    }
    substr(x, 1, 10)
  })

  clean_dates <- unlist(clean_dates)[1]

  # Validate with format YYYY-MM-DD.
  date <- tryCatch(
    as.character(as.Date(clean_dates, format = "%Y-%m-%d")),
    error = function(cond) {
      NULL # nocov
    }
  )

  date <- clean_str(date)
  date
}

#' Map `X-schema.org-keywords`, as in \CRANpkg{codemetar}
#' @noRd
get_desc_keywords <- function(pkg) {
  kword <- pkg$get("X-schema.org-keywords")

  kword <- clean_str(kword)
  kword <- unname(kword)

  if (is.null(kword)) {
    return(kword)
  }

  kword <- unlist(strsplit(kword, ",", fixed = TRUE))
  kword <- unique(unlist(lapply(kword, clean_str), use.names = FALSE))

  if (length(kword) == 0) {
    return(NULL)
  }

  if (length(kword) == 1) {
    kword <- as.list(kword)
  }

  kword
}

#' Mapped to License
#' @noRd
get_desc_license <- function(pkg) {
  licenses <- pkg$get_field("License")

  # Split alternative licenses and license-file qualifiers.
  split <- unlist(strsplit(licenses, "\\s*(?:\\||\\+)\\s*", perl = TRUE))

  # Clean leading and trailing blanks.
  split <- unique(trimws(split))

  licenses_df <- data.frame(LICENSE = split)

  # Read mapping.

  # Merge.
  licenses_df <- merge(licenses_df, cffr::cran_to_spdx)

  # Clean results.
  licenses_list <- lapply(licenses_df$SPDX, clean_str)
  licenses_list <- drop_null(licenses_list)

  license_char <- unique(unlist(licenses_list))

  license_char
}

#' Get the URL of the package repository
#'
#' Use, in this order, a URL in `Repository`, Bioconductor when `biocViews` is
#' present, CRAN when declared in `Repository` and the available repositories.
#'
#' @param pkg A `description` object.
#' @returns A URL, or `NULL` when the package is not found.
#' @noRd
get_desc_repository <- function(pkg) {
  name <- pkg$get("Package")
  repo <- clean_str(pkg$get("Repository"))

  if (is_url(repo)) {
    return(repo)
  }

  if (is_bioconductor_desc(pkg)) {
    return("https://bioconductor.org/")
  }

  if (is_substring(repo, "^CRAN$")) {
    return(cran_package_url(name))
  }

  search_on_repos(name)
}

is_bioconductor_desc <- function(pkg) {
  # biocViews is required in Bioconductor packages.
  # http://contributions.bioconductor.org/description.html#biocviews
  !is.null(clean_str(pkg$get("biocViews")))
}

cran_package_url <- function(name) {
  paste0("https://CRAN.R-project.org/package=", name)
}

#' Mapped to Package and Title
#' @noRd
get_desc_title <- function(pkg) {
  title <- paste0(pkg$get("Package"), ": ", pkg$get("Title"))

  title <- clean_str(title)
  title
}

#' Mapped to `URL` and `BugReports`.
#' Additional URLs as identifiers.
#' @noRd
get_desc_urls <- function(pkg) {
  url <- pkg$get_urls()
  allurls <- desc_all_urls(pkg, url)

  # If there are no URLs, return as `NULL`.
  if (length(allurls) == 0) {
    return(list(url = NULL))
  }

  # Extract repository URL.
  repo_line <- desc_repository_url_index(allurls)
  repository_code <- clean_str(allurls[repo_line][1])

  if (!is.na(repo_line)) {
    remaining <- allurls[-repo_line]
  } else {
    remaining <- allurls
  }

  url_data <- desc_primary_url(remaining, repository_code)

  list(
    repo = clean_str(repository_code),
    url = url_data$url,
    identifiers = desc_url_identifiers(url_data$remaining)
  )
}

desc_all_urls <- function(pkg, url = pkg$get_urls()) {
  issues <- tryCatch(pkg$get_field("BugReports")[1], error = function(cond) {
    pkg$get_urls()
  })
  issues <- desc_clean_issue_url(issues)

  allurls <- unique(c(issues, url))
  allurls[is_url(allurls)]
}

desc_clean_issue_url <- function(issues) {
  issues <- gsub("/-/issues$", "", issues)
  gsub("/issues$", "", issues)
}

desc_repository_url_index <- function(urls) {
  grep(desc_repository_domains(), urls, ignore.case = TRUE)[1]
}

desc_repository_domains <- function() {
  paste0(
    c(
      "github.com",
      "www.github.com",
      "gitlab.com",
      "r-forge.r-project.org",
      "bitbucket.org",
      "codeberg.org"
    ),
    collapse = "|"
  )
}

desc_primary_url <- function(remaining, repository_code) {
  # Use the first remaining URL. If there is none, use the repository URL.
  if (isTRUE(length(remaining) > 0)) {
    return(list(url = clean_str(remaining[1]), remaining = remaining[-1]))
  }

  list(url = clean_str(repository_code), remaining = remaining)
}

desc_url_identifiers <- function(urls) {
  if (!isTRUE(length(urls) > 0)) {
    return(NULL)
  }

  lapply(urls, function(x) {
    list(type = "url", value = clean_str(x))
  })
}

desc_gh_keywords <- function(desc_keywords, gh_topics) {
  unique(c(desc_keywords, gh_topics))
}

#' Mapped to Version
#' @noRd
get_desc_version <- function(pkg) {
  version <- pkg$get("Version")

  version <- clean_str(version)
  version <- unname(version)

  version
}

#' Extract topics as keywords for GitHub-hosted packages
#' @noRd
get_gh_topics <- function(x) {
  # Only for GitHub repositories.
  if (!is_github(x)) {
    return(NULL)
  }

  # Get topics from the repository.
  api_url <- gh_topics_api_url(x)
  fetch <- getOption("cffr.fetch_gh_topics", fetch_gh_topics)
  topics <- fetch(api_url)

  if (is.null(topics)) {
    return(NULL)
  }

  remotetopics <- lapply(topics, clean_str)
  remotetopics <- unique(unlist(remotetopics))

  # If there are no topics, return NULL.
  if (length(remotetopics) == 0) {
    return(NULL)
  }

  remotetopics
}

fetch_gh_topics <- function(
  api_url,
  tmpfile = NULL,
  downloader = download.file
) {
  remove_tmpfile <- is.null(tmpfile)
  if (remove_tmpfile) {
    tmpfile <- cff_tempfile(fileext = ".json")
    on.exit(unlink(tmpfile), add = TRUE)
  }

  # Check whether GITHUB_TOKEN or GITHUB_PAT is set.
  # Tests can quickly reach the GitHub API limit without authentication.
  # Authenticate to increase the limit.
  # Try to get a stored token.
  token <- c(Sys.getenv(c("GITHUB_TOKEN", "GITHUB_PAT")))
  token <- token[!token %in% c(NA, NULL, "")][1]

  ghtoken <- paste("token", token)

  # Try with the token.
  res <- tryCatch(
    downloader(
      api_url,
      tmpfile,
      quiet = TRUE,
      headers = c(Authorization = ghtoken),
      mode = "wb"
    ),
    warning = function(e) {
      TRUE
    },
    error = function(e) {
      TRUE
    }
  )

  # If it fails, try with a normal call.
  if (isTRUE(res)) {
    # Regular call.
    res <- tryCatch(
      downloader(api_url, tmpfile, quiet = TRUE, mode = "wb"),
      warning = function(e) {
        TRUE
      },
      error = function(e) {
        TRUE
      }
    )
  }

  if (isTRUE(res)) {
    return(NULL)
  }

  jsonlite::read_json(tmpfile)$topics
}

gh_topics_api_url <- function(x) {
  paste0(
    "https://api.github.com/repos",
    "/",
    gsub("^http[a-z]://github.com/", "", x["repository-code"])
  )
}

get_desc_sha <- function(pkg) {
  sha <- pkg$get("RemoteSha")

  sha <- clean_str(sha)
  sha <- unname(sha)

  sha
}

get_desc_doi <- function(pkg) {
  package <- pkg$get("Package")
  repository <- clean_str(pkg$get("Repository"))
  on_cran <- identical(repository, "CRAN") ||
    identical(search_on_repos(package), cran_package_url(package))

  if (!on_cran) {
    return(NULL)
  }

  doi <- paste0("10.32614/CRAN.package.", package)
  clean_str(doi)
}
