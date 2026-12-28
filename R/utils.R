# Utility functions used in the package.

#' Clean strings
#'
#' @param str A string to be cleaned.
#' @noRd
clean_str <- function(str) {
  # Collapse to a single string.
  str <- unlist(paste(str, collapse = " "))

  clean <- gsub("[\n\r]", " ", str)
  clean <- gsub("\\s+", " ", clean)
  clean <- gsub("\\{", "", clean)
  clean <- gsub("\\}", "", clean)
  clean <- gsub("^NA$", "", clean)
  clean <- gsub("\\s{2,}", " ", clean)
  clean <- trimws(clean)
  # Collapse to a single character value.
  clean <- paste(clean, collapse = " ")

  if (!nzchar(clean)) {
    return(NULL)
  }
  # Normalize encoding.
  enc <- Encoding(clean)

  if (enc != "UTF-8") {
    clean <- iconv(clean, to = "UTF-8")
  }

  clean
}

#' Drop `NULL` values from a list
#' @param x A list to be cleaned.
#' @source https://github.com/cboettig/codemeta/blob/master/R/utils.R
#' @noRd
drop_null <- function(x) {
  # Return objects already processed.
  if (inherits(x, "cff")) {
    return(x)
  }
  x[lengths(x) != 0]
}

cff_tempfile <- function(fileext = "") {
  tempfile(fileext = fileext)
}

#' Pretty-print snapshots
#' @noRd
print_snapshot <- function(title = "----", obj) {
  cat("\n\n##", title, "\n\n")
  print(obj)
  cat("\n---")
}

get_avail_on_init <- function() {
  getOption("cffr.available_packages", avail_on_init) # nocov
}

#' Search for a package in available repositories
#' @param name Name of the package.
#' @param avail Data frame with available packages. See
#'   [utils::available.packages()].
#' @param repos Vector of repositories.
#' @noRd
search_on_repos <- function(
  name,
  avail = get_avail_on_init(),
  repos = getOption("cffr.repos", detect_repos())
) {
  get <- avail[name == avail$Package, "Repository"]

  get <- clean_str(get)

  if (is.null(get)) {
    return(NULL)
  }

  # Try to find the package in CRAN.
  cran_repo <- clean_str(repos["CRAN"])

  if (!is.null(cran_repo)) {
    cran_repo <- normalize_repository_url(cran_repo)
    repository_urls <- normalize_repository_url(get)
    on_cran <- any(
      repository_urls == cran_repo |
        startsWith(repository_urls, paste0(cran_repo, "/"))
    )
  } else {
    on_cran <- FALSE
  }

  if (on_cran) {
    # Canonical URL to CRAN.

    repos <- paste0("https://CRAN.R-project.org/package=", name)
    return(repos)
  }

  repos <- gsub("src/contrib$", "", get)

  repos
}

normalize_repository_url <- function(x) {
  authority <- regexpr("^https?://[^/]+", x, ignore.case = TRUE)
  regmatches(x, authority) <- tolower(regmatches(x, authority))
  sub("/+$", "", x)
}

#' Detect current repositories
#'
#' Detect the current repositories of the user. If not set, use CRAN.
#' @param repos Current repositories setup.
#' @noRd
detect_repos <- function(repos = getOption("repos")) {
  # Ignore RSPM.
  repos <- repos[names(repos) != "RSPM"]
  repos <- repos[!grepl("rspm", repos, fixed = TRUE)]
  repos <- repos[!grepl("posit", repos, fixed = TRUE)]
  repos <- repos[!grepl("rstudio", repos, fixed = TRUE)]

  # Use 0-Cloud when CRAN is not set.
  if (!is_url(repos["CRAN"])) {
    repos["CRAN"] <- "https://cloud.r-project.org/"
  }

  repos
}

#' Fuzzy match key names
#'
#' @description
#' Proposed by @sckott
#' @inheritParams cff_create
#' @noRd
fuzzy_keys <- function(keys) {
  nm <- names(keys)
  names(keys) <- gsub("_", "-", nm, fixed = TRUE)
  valid_keys <- unique(c(
    cff_schema_keys(),
    cff_schema_definitions_entity(),
    cff_schema_definitions_person(),
    cff_schema_definitions_refs()
  ))
  names <- names(keys)
  # Check valid keys as is.
  is_valid_key <- names %in% valid_keys

  # Try fuzzy matching when not all keys are valid.
  if (isFALSE(all(is_valid_key))) {
    names_fuzzy <- names[!(is_valid_key)]

    keys_match <- lapply(
      names_fuzzy,
      agrep,
      valid_keys,
      ignore.case = TRUE,
      value = TRUE,
      fixed = TRUE
    )

    # Replace missing correspondences.
    keys_match <- unlist(lapply(keys_match, function(x) {
      if (length(x) == 0) {
        return("No match, removing.")
      }
      x[1]
    }))

    bullets <- rep("v", length(keys_match))
    bullets[keys_match == "No match, removing."] <- "x"
    names_formatted <- paste0("{.field ", escape_cli_markup(names_fuzzy), "}")
    matches_formatted <- ifelse(
      keys_match == "No match, removing.",
      keys_match,
      paste0("{.field ", escape_cli_markup(keys_match), "}")
    )
    ll <- paste0(names_formatted, ": ", matches_formatted)
    names(ll) <- bullets

    cli::cli_alert_info(paste0(
      "Found {length(names_fuzzy)} unknown key{?s}. ",
      "Trying to map {?it/them}:"
    ))
    cli::cli_bullets(ll)
    # Update names.
    names[!is_valid_key] <- keys_match
  }

  new_keys <- keys
  names(new_keys) <- names

  new_keys <- new_keys[names %in% valid_keys]

  new_keys
}

escape_cli_markup <- function(x) {
  x <- gsub("{", "{{", x, fixed = TRUE)
  gsub("}", "}}", x, fixed = TRUE)
}

guess_cff_named_part <- function(x) {
  nms <- names(x)
  # Search for names.
  is_person <- any(grepl("^name$|family|given|particle", nms))
  if (is_person) {
    return("cff_pers")
  }

  # Valid full `CITATION.cff` file.
  is_full <- any(grepl("cff-version|message", nms))
  if (is_full) {
    return("cff_full")
  }

  # Reference.
  is_ref <- any(grepl("title|type", nms))
  if (is_ref) {
    return("cff_ref")
  }

  # Otherwise.
  "unclear"
}

guess_cff_part <- function(x) {
  named <- is_named(x)
  if (named) {
    return(guess_cff_named_part(x))
  }

  # Look at the first element.
  guess <- guess_cff_named_part(x[[1]])

  fin <- switch(
    guess,
    "cff_pers" = "cff_pers_lst",
    "cff_ref" = "cff_ref_lst",
    "unclear"
  )

  fin
}

detect_x_source <- function(x) {
  if (any(missing(x), is.null(x))) {
    return("indev")
  }

  if (is_cff(x)) {
    return("cff_obj")
  }

  x <- as.character(x)[1]
  instpack <- as.character(installed.packages()[, "Package"])

  if (x %in% instpack) {
    return("package")
  }

  if (grepl("\\.cff$", x, ignore.case = TRUE)) {
    return("cff_citation")
  }
  if (grepl("\\.bib$", x, ignore.case = TRUE)) {
    return("bib")
  }
  if (grepl("citat", x, ignore.case = TRUE)) {
    return("citation")
  }
  if (grepl("desc", x, ignore.case = TRUE)) {
    return("description")
  }

  "dontknow"
}

file_path_or_null <- function(x) {
  x_c <- clean_str(x)
  if (is.null(x_c)) {
    return(x)
  }
  if (file_exist_abort(x)) {
    return(x)
  }
  NULL
}

cff_read_description_file <- function(path) {
  file <- if (dir.exists(path)) file.path(path, "DESCRIPTION") else path
  lines <- readLines(file, warn = FALSE)
  encoding_line <- grep("^Encoding:[[:space:]]*", lines, useBytes = TRUE)
  if (length(encoding_line) != 1L) {
    return(desc::desc(path))
  }

  encoding <- trimws(sub("^Encoding:", "", lines[encoding_line]))
  if (toupper(encoding) == "UTF-8") {
    return(desc::desc(path))
  }

  # Convert legacy DCF bytes before read.dcf() escapes invalid UTF-8.
  if (!all(validUTF8(lines))) {
    lines <- iconv(lines, from = encoding, to = "UTF-8")
  }
  lines[encoding_line] <- "Encoding: UTF-8"
  pkg <- desc::desc(text = paste(lines, collapse = "\n"))
  pkg$set("Encoding", encoding)
  pkg
}

clean_package_meta <- function(meta) {
  if (!inherits(meta, "packageDescription")) {
    # Add encoding.
    meta <- list()
    meta$Encoding <- "UTF-8"
    return(meta)
  }

  # Convert to a `desc` object.

  # First write to a DCF file.
  tmp <- cff_tempfile(fileext = "DESCRIPTION")
  on.exit(unlink(tmp), add = TRUE)
  meta_unl <- unclass(meta)
  write.dcf(meta_unl, tmp)
  pkg <- cff_read_description_file(tmp)
  pkg$coerce_authors_at_r()
  # Extract package data.
  meta <- pkg$get(pkg$fields())

  # Clean missing values and drop empty fields.
  meta <- drop_null(lapply(meta, clean_str))

  # Check encoding.
  meta <- lapply(meta, enc2utf8)
  if (is.null(meta$Encoding)) {
    meta$Encoding <- "UTF-8"
  }
  meta
}

# Convert a `DESCRIPTION` object to a metadata object with `desc`.
desc_to_meta <- function(x) {
  src <- x
  my_meta <- cff_read_description_file(src)
  my_meta$coerce_authors_at_r()

  # Convert to a list.
  my_meta_l <- my_meta$get(my_meta$fields())
  my_meta_l <- as.list(my_meta_l)
  v_nas <- vapply(my_meta_l, is.na, logical(1))
  my_meta_l <- my_meta_l[!v_nas]

  meta_proto <- packageDescription("cffr")

  class(my_meta_l) <- class(meta_proto)
  attr(my_meta_l, "file") <- x

  my_meta_l
}
