#' Install a \CRANpkg{cffr} GitHub Actions workflow
#'
#' @description
#' This function installs a
#' [GitHub Actions](https://github.com/features/actions) workflow in your
#' repository. The workflow
#' updates your `CITATION.cff` file when any of these events occur:
#' - You publish a new release of the package.
#' - You push changes to your `DESCRIPTION` or `inst/CITATION` file to the
#'   `main` or `master` branch.
#' - You run the workflow manually.
#'
#' @details
#' If `path` contains an `.Rbuildignore` file, this function also adds the
#' pattern `"^\.github$"` to it.
#'
#' Workflow triggers can be modified. See
#' ```{r, echo=FALSE, results='asis'}
#'
#' cat(paste0(" [Events that trigger workflows]",
#'            "(https://docs.github.com/en/actions/learn-github-actions/",
#'            "events-that-trigger-workflows)."))
#'
#' ```
#'
#' @param path Project root directory.
#' @param overwrite A logical value. If `TRUE`, overwrite an existing workflow.
#'
#' @inherit cff_git_hook return
#'
#' @family git
#' @encoding UTF-8
#' @export
#'
#' @examples
#' \dontrun{
#' cff_gha_update()
#' }
cff_gha_update <- function(path = ".", overwrite = FALSE) {
  destdir <- file.path(path, ".github", "workflows")
  checkdir <- dir.exists(destdir)

  if (isFALSE(checkdir)) {
    cli::cli_alert_info("Creating directory {.path {destdir}}.")
    dir.create(destdir, recursive = TRUE, showWarnings = FALSE)
  }

  newfile <- file.path(destdir, "update-citation-cff.yaml")

  if (!file_exist_abort(newfile) || isTRUE(overwrite)) {
    copied <- cff_copy_workflow(
      system.file("yaml/update-citation-cff.yaml", package = "cffr"),
      newfile,
      overwrite = TRUE
    )
    if (!isTRUE(copied)) {
      cli::cli_abort(c(
        "Cannot install workflow at {.file {newfile}}.",
        "i" = "Check write permissions for {.path {destdir}}."
      ))
    }
    cli::cli_alert_success("Workflow installed at {.file {newfile}}.")
  } else {
    cli::cli_alert_warning(paste0(
      "Workflow file {.file {newfile}} already exists. ",
      "Set {.arg overwrite} to {.val TRUE} to overwrite it."
    ))
  }

  rbuildignore <- file.path(path, ".Rbuildignore")

  if (file_exist_abort(rbuildignore)) {
    ignore <- readLines(rbuildignore)

    # Add `.github` if it is not already present.
    if (!("^\\.github$" %in% ignore)) {
      ignore <- c(ignore, "^\\.github$")
      ignore <- unique(ignore)
      cli::cli_alert_info("Adding {.path .github} to {.file .Rbuildignore}.")
      writeLines(ignore, rbuildignore)
    }
  }

  invisible()
}

cff_copy_workflow <- function(from, to, overwrite) {
  file.copy(from, to, overwrite = overwrite)
}
