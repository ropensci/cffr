#' Check whether a string is an email
#' @param email A string to be evaluated.
#' @noRd
is_email <- function(email) {
  if (is.null(email)) {
    return(FALSE)
  }

  email <- trimws(as.character(email))

  # See the CFF validation schema.
  x <- grepl(
    "^[\\S]+@[\\S]+\\.[\\S]{2,}$",
    email,
    ignore.case = TRUE,
    perl = TRUE
  )
  x
}

#' Check whether a string is a URL
#' @param url A URL to be evaluated.
#' @noRd
is_url <- function(url) {
  if (is.null(url)) {
    return(FALSE)
  }

  x <- grepl("^(https|http|ftp|sftp)://.+", url)
  x
}

#' Check whether a string matches a regular expression
#'
#' @param x A string or `NULL`.
#' @param sub A regular expression, as used by [base::grep()].
#' @returns A logical value. It is `FALSE` when `x` is `NULL`.
#' @noRd
is_substring <- function(x, sub) {
  if (is.null(x)) {
    return(FALSE)
  }

  if (isTRUE(grep(sub, x) == 1)) {
    TRUE
  } else {
    FALSE
  }
}

#' Check whether an object is a `cff` object
#' @param x An object to be evaluated.
#' @noRd
is_cff <- function(x) {
  inherits(x, "cff")
}

#' Check whether a path has the `.cff` extension
#'
#' Neither the existence nor the content of the file is checked.
#'
#' @param x A path to be evaluated.
#' @returns A logical value.
#' @noRd
is_cff_file <- function(x) {
  src <- detect_x_source(x)
  val <- src == "cff_citation"
  val
}

#' Check whether the `repository-code` key is a GitHub URL
#' @param x A `cff` object or a list with a `repository-code` element.
#' @returns A logical value.
#' @noRd
is_github <- function(x) {
  res <- isTRUE(grep("^http[a-z]://github.com/", x["repository-code"]) == 1)

  res
}

#' Check whether an object has names
#' @param x An object to be evaluated.
#' @noRd
is_named <- function(x) {
  !is.null(names(x))
}
