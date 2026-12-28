# nocov start

#' Cache the available packages on package load
#'
#' Store the package names and repositories in `avail_on_init`, which is used
#' by `search_on_repos()`.
#' @noRd
.onLoad <- function(libname, pkgname) {
  avail_on_init <- as.data.frame(available.packages(
    repos = detect_repos()
  ))[, c("Package", "Repository")]

  assign("avail_on_init", avail_on_init, envir = parent.env(environment()))
}

# nocov end
