#' Use a Git pre-commit hook `r lifecycle::badge("experimental")`
#'
#' @description
#' Install a
#'
#' ```{r, echo=FALSE, results='asis'}
#'
#' cat(paste0(" [pre-commit hook]",
#'            "(https://git-scm.com/book/en/v2/Customizing-Git-Git-Hooks",
#'            "#_committing_workflow_hooks)"))
#'
#' ```
#' that reminds you to update your `CITATION.cff` file. This is a wrapper around
#' [usethis::use_git_hook()].
#'
#' @details
#' This function installs a pre-commit hook using
#' [usethis::use_git_hook()].
#'
#' A pre-commit hook is a script that identifies simple issues before
#' submission to code review. This pre-commit hook warns you if any of the
#' following conditions are met:
#' - You included your `DESCRIPTION` or `inst/CITATION` file in a commit but
#'   did not include your `CITATION.cff` file and the `CITATION.cff` file is
#'   "older" than your `DESCRIPTION` or `inst/CITATION` file.
#' - You included your `DESCRIPTION` or `inst/CITATION` file in a commit and
#'   updated your `CITATION.cff` file but did not include it in your commit.
#'
#' # A word of caution
#'
#' The pre-commit hook may prevent you from committing if you are not updating
#' your `CITATION.cff` file. However, the detection mechanism is not perfect
#' and may be triggered even if you have attempted to update your
#' `CITATION.cff` file.
#'
#' This typically occurs when you have updated your `DESCRIPTION` or
#' `inst/CITATION` files but those changes do not affect your
#' `CITATION.cff` file, for example, when you add new dependencies.
#'
#' In those cases, you can override the check by running
#' `git commit --no-verify` in the terminal.
#'
#' If you are using **RStudio**, you can also run this command from an \R
#' script by selecting that line and sending it to the terminal with:
#'
#' - Windows and Linux: `Ctrl+Alt+Enter`.
#' - macOS: `Cmd+Option+Return`.
#'
#' # Removing the Git pre-commit hook
#'
#' You can remove the pre-commit hook using `cff_git_hook_remove()`. This
#' function deletes the whole `.git/hooks/pre-commit` file, including any other
#' checks that you may have added to it.
#'
#' @returns
#' Invisibly returns `NULL`. This function is called for its side effects.
#'
#' @seealso
#' - [usethis::use_git_hook()], which is the underlying function used by
#'   `cff_git_hook_install()`.
#' - [usethis::use_git()] and related functions of \CRANpkg{usethis} for using
#'   Git with \R packages.
#'
#' @family git
#' @name cff_git_hook
#'
#' @encoding UTF-8
#' @export
#'
#' @examples
#' \dontrun{
#' cff_git_hook_install()
#' }
#'
cff_git_hook_install <- function() {
  # nocov start
  bash_file <- system.file("bash/citation-cff-pre-commit.sh", package = "cffr")

  if (cff_has_usethis()) {
    usethis::use_git_hook("pre-commit", readLines(con = bash_file))
  } else {
    cli::cli_abort(c(
      "The {.pkg usethis} package is required for the pre-commit hook.",
      "i" = 'Install it with {.run install.packages("usethis")}.'
    ))
  }
  invisible()
  # nocov end
}

# nocov start
cff_has_usethis <- function() {
  requireNamespace("usethis", quietly = TRUE)
}
# nocov end

#' @rdname cff_git_hook
#' @encoding UTF-8
#' @export
cff_git_hook_remove <- function() {
  # nocov start
  hookfile <- file.path(".git", "hooks", "pre-commit")

  if (file_exist_abort(hookfile)) {
    cli::cli_alert_info("Removing Git pre-commit hook from {.file {hookfile}}.")
    unlink(hookfile, force = TRUE)
  }

  invisible()
  # nocov end
}
