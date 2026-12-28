#' Write a `CITATION.cff` file
#'
#' @description
#' `cff_write()` is the primary workflow for package development.
#'
#' This function writes a `CITATION.cff` file for a given package. It wraps
#' [cff_create()] to create the [`cff`] object, then writes it to a
#' YAML-formatted file in one command.
#'
#' @details
#' For details of `authors_roles` and dependency extraction, see [cff_create()].
#'
#' The `x` argument identifies the metadata source. It does not determine the
#' output directory. This allows you to create a `CITATION.cff` file from a
#' package or file located outside the current working directory.
#'
#' When creating and writing a `CITATION.cff` file for a package in the current
#' working directory, this function adds the pattern `"^CITATION\.cff$"` to
#' the local `.Rbuildignore` file.
#'
#' @param outfile The name and path of the `CITATION.cff` to be created.
#'   Relative paths are resolved from the current working directory,
#'   independently of the source specified in `x`.
#' @param r_citation A logical value. If `TRUE`, the \R package
#'   citation (`inst/CITATION`) is created or replaced relative to the current
#'   working directory. **No backup copy is kept**, but the original file is
#'   restored if an error occurs before it is replaced. For more control, use
#'   [cff_write_citation()].
#' @param verbose A logical value. If `TRUE`, the function displays
#'   informative messages.
#' @param validate A logical value. If `TRUE`, validate the new file with
#'   [cff_validate()].
#' @param encoding The name of the encoding used to write `outfile`. Default is
#'   `"UTF-8"`, but it can be any other value accepted by [base::iconv()], such
#'   as `"ASCII//TRANSLIT"`.
#' @inheritParams cff_create
#'
#' @returns
#' Invisibly returns the generated [`cff`] object. This function is called
#' primarily for its side effect of writing a `CITATION.cff` file.
#'
#' @seealso
#' ```{r child = "man/chunks/schema-guide.Rmd"}
#' ```
#'
#' @family core
#' @family writing
#' @encoding UTF-8
#' @export
#'
#' @examples
#' \donttest{
#' tmpfile <- tempfile(fileext = ".cff")
#' cff_obj <- cff_write("jsonlite", outfile = tmpfile)
#'
#' cff_obj
#'
#' # Force cleanup.
#' file.remove(tmpfile)
#' }
cff_write <- function(
  x,
  outfile = "CITATION.cff",
  keys = list(),
  cff_version = "1.2.0",
  gh_keywords = TRUE,
  r_citation = FALSE,
  dependencies = TRUE,
  validate = TRUE,
  verbose = TRUE,
  authors_roles = c("aut", "cre"),
  encoding = "UTF-8"
) {
  # Use the working directory when `x` is missing.
  if (missing(x)) {
    x <- getwd()
  }

  # Issue 86: set `inst/CITATION` aside so it does not feed the new metadata.
  # Restore it if the function exits before regenerating the file.
  stash <- cff_stash_r_citation(r_citation)
  completed <- FALSE
  on.exit(cff_unstash_r_citation(stash, restore = !completed), add = TRUE)

  citat <- cff_create(
    x,
    keys = keys,
    cff_version = cff_version,
    gh_keywords = gh_keywords,
    dependencies = dependencies,
    authors_roles = authors_roles
  )

  outfile <- cff_normalize_outfile(outfile)
  cff_write_file(citat, outfile, encoding, verbose)
  cff_update_rbuildignore(x, outfile, verbose)

  if (validate) {
    cff_validate(outfile, verbose)
  }

  # Update `inst/CITATION` when requested.
  auto_r_citation(r_citation = r_citation, outfile = outfile, verbose = verbose)
  completed <- TRUE

  invisible(citat)
}

#' Set the existing `inst/CITATION` file aside
#'
#' Move the file to a temporary location. Stop without modifying it when it
#' cannot be copied.
#'
#' @param r_citation A logical value. If `FALSE`, do nothing.
#' @param call The execution environment used to report errors.
#' @returns A list with the original `path` and the temporary `backup`, or
#'   `NULL` when there is nothing to set aside.
#' @noRd
cff_stash_r_citation <- function(r_citation, call = parent.frame()) {
  path <- file.path(getwd(), "inst", "CITATION")

  if (!r_citation || !file_exist_abort(path)) {
    return(NULL)
  }

  backup <- cff_tempfile()
  if (!isTRUE(cff_copy_backup(path, backup))) {
    cli::cli_abort(
      c(
        "Cannot back up {.file inst/CITATION}.",
        "i" = "The original file has not been modified."
      ),
      class = "cffr_error_backup",
      call = call
    )
  }
  unlink(path)

  list(path = path, backup = backup)
}

#' Discard or restore the file set aside by `cff_stash_r_citation()`
#'
#' @param stash The value returned by `cff_stash_r_citation()`.
#' @param restore A logical value. If `TRUE`, copy the file back to its
#'   original path, replacing any partially written file.
#' @returns `NULL`, invisibly.
#' @noRd
cff_unstash_r_citation <- function(stash, restore) {
  if (is.null(stash)) {
    return(invisible(NULL))
  }

  if (restore) {
    file.copy(stash$backup, stash$path, overwrite = TRUE)
  }
  unlink(stash$backup)

  invisible(NULL)
}

cff_normalize_outfile <- function(outfile) {
  # Ensure the output file uses a `.cff` extension.
  if (!is_substring(outfile, ".cff$")) {
    outfile <- paste0(outfile, ".cff")
  }

  outfile
}

cff_write_file <- function(citat, outfile, encoding, verbose) {
  cff_ensure_output_dir(outfile)

  full_text <- cff_output_lines(citat)
  fh <- file(outfile, encoding = encoding)
  # `writeLines()` opens and closes `fh` but does not destroy it.
  on.exit(close(fh))
  writeLines(full_text, fh)

  if (verbose) {
    cli::cli_alert_success("{.file {outfile}} generated.")
  }
}

cff_ensure_output_dir <- function(outfile) {
  outdir <- dirname(outfile)

  if (!dir.exists(outdir)) {
    dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
  }
}

cff_output_lines <- function(citat) {
  # See https://github.com/r-universe-org/help/issues/382
  # Write `CITATION.cff` with a header comment.
  header <- c(
    "# ------------------------------------------------",
    "# CITATION.cff file created with {cffr} R package",
    "# See also: https://docs.ropensci.org/cffr/",
    "# ------------------------------------------------",
    " "
  )

  # Make the best effort to get the encoding right.
  header <- enc2utf8(header)
  out_yaml <- enc2utf8(capture.output(print(citat)))
  enc2utf8(c(header, out_yaml, ""))
}

cff_update_rbuildignore <- function(x, outfile, verbose) {
  # Add `CITATION.cff` to `.Rbuildignore`.
  if (is_cff(x) || x != getwd() || !file_exist_abort(".Rbuildignore")) {
    return(invisible(NULL))
  }

  ignore <- readLines(".Rbuildignore")

  # Add the file if it is not already present.
  if ("^CITATION\\.cff$" %in% ignore) {
    return(invisible(NULL))
  }

  ignore <- unique(c(ignore, "^CITATION\\.cff$"))

  if (verbose) {
    cli::cli_alert_info("Adding {.file CITATION.cff} to {.file .Rbuildignore}.")
  }
  writeLines(ignore, ".Rbuildignore")

  invisible(NULL)
}

auto_r_citation <- function(
  r_citation = TRUE,
  outfile = "CITATION.cff",
  verbose = TRUE
) {
  # Do nothing.
  if (isFALSE(r_citation)) {
    return(invisible(NULL))
  }

  # Otherwise update `inst/CITATION`.
  if (verbose) {
    cli::cat_rule(
      cli::format_inline("Updating {.file inst/CITATION}"),
      col = "cyan",
      line = 2
    )
  }
  cffobj <- cff_read(outfile)
  fpath <- "./inst/CITATION"

  cff_write_citation(cffobj, file = fpath, verbose = verbose)
}
