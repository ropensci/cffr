#' Create a [`cff`] object from multiple sources
#'
#' @description
#' Create a full, possibly valid [`cff`] object from a given source. This
#' object can be written to a `CITATION.cff` file with [cff_write()]. See
#' **Examples**.
#'
#' This function performs most metadata extraction and conversion in
#' \CRANpkg{cffr}.
#'
#' @param x The source used to generate the [`cff`] object. It can be:
#'   - A missing value, which retrieves the `DESCRIPTION` file from your
#'     in-development \R package.
#'   - An existing [`cff`] object.
#'   - The name of an installed package (`"jsonlite"`).
#'   - A path to a `DESCRIPTION` file (`"./DESCRIPTION"`).
#'
#' @param keys A list of additional keys to add to the [`cff`] object. See
#'   [cff_modify()].
#' @param cff_version The Citation File Format schema version used for the
#'   generated metadata.
#' @param gh_keywords A logical value. If `TRUE` and the package is hosted on
#'   GitHub, add the repository topics as keywords.
#' @param dependencies A logical value. If `TRUE`, add installed package
#'   dependencies to the `references` CFF key. See **Details**.
#' @param authors_roles Roles to be considered as authors of the package when
#'   generating the `CITATION.cff` file. See **Details**.
#'
#' @returns A [`cff`] object.
#'
#' @details
#' The `preferred-citation` key is added only when a `CITATION` file is found.
#' If `x` is a path to a `DESCRIPTION` file, `cff_create()` looks for
#' `inst/CITATION` or `CITATION` in the same directory. Otherwise, the result
#' contains only the information provided in `DESCRIPTION`.
#'
#' When `inst/CITATION` is present, every field from the package's
#' `DESCRIPTION`, including custom fields, is made available to that file
#' through its `meta` object. If the file cannot be evaluated with those
#' metadata, `cff_create()` does not retry with metadata from another package.
#'
#' When `dependencies = TRUE`, `cff_create()` starts from the reference that
#' [utils::citation()] generates automatically from the `DESCRIPTION` file of
#' each installed dependency (`auto = TRUE`). The `CITATION` files of the
#' dependencies are not used. Citation fields such as title, abstract, authors
#' and year are preserved. Each reference is adapted to the CFF
#' software-reference type and enriched with the dependency scope and version
#' constraint from the source `DESCRIPTION`, URLs and repository information
#' from the installed dependency's `DESCRIPTION` and the canonical CRAN DOI only
#' when the dependency is available from CRAN. A release date, when present,
#' determines the year, with the citation year retained otherwise.
#'
#' By default, only persons whose role in the `DESCRIPTION` file of the package
#' is author (`"aut"`) or maintainer (`"cre"`) are considered package authors.
#' The default setting can be controlled with the `authors_roles` argument. See
#' **Details** on [utils::person()] for additional information about person
#' roles.
#'
#' @seealso
#' ```{r child = "man/chunks/schema-guide.Rmd"}
#' ```
#'
#' - `vignette("cffr", package = "cffr")` shows an introduction to
#'   manipulating [`cff`] objects.
#' - `vignette("r-cff", package = "cffr")` provides details about how the
#'   metadata of a package is mapped to produce a `cff` object.
#'
#' @family core
#' @export
#' @encoding UTF-8
#' @examples
#' \donttest{
#' # Installed package.
#' cff_create("jsonlite")
#'
#' # Demo file.
#' demo_file <- system.file("examples/DESCRIPTION_basic", package = "cffr")
#' cff_create(demo_file)
#'
#' # Add additional keys.
#'
#' newkeys <- list(
#'   message = "This overwrites keys",
#'   abstract = "New abstract",
#'   keywords = c("A", "new", "list", "of", "keywords"),
#'   authors = as_cff_person("New author")
#' )
#'
#' cff_create(demo_file, keys = newkeys)
#'
#' # Update a key in a list, such as authors or contacts.
#' # Add a new contact.
#'
#' old <- cff_create(demo_file)
#'
#' new_contact <- append(
#'   old$contact,
#'   as_cff_person(person(
#'     given = "I am",
#'     family = "New Contact"
#'   ))
#' )
#'
#' cff_create(demo_file, keys = list("contact" = new_contact))
#' }
cff_create <- function(
  x,
  keys = list(),
  cff_version = "1.2.0",
  gh_keywords = TRUE,
  dependencies = TRUE,
  authors_roles = c("aut", "cre")
) {
  # Guess source.
  # Use the working directory when `x` is missing.
  if (missing(x)) {
    x <- getwd()
  }
  hint_source <- cff_source_hint(x)
  error_call <- environment()

  abort_invalid_cff_source(hint_source, call = error_call)

  # Build the CFF object and return paths if any.
  result_paths <- build_cff_and_paths(
    x,
    cff_version,
    gh_keywords,
    dependencies,
    authors_roles,
    hint_source,
    call = error_call
  )

  desc_path <- result_paths[["desc_path"]]
  cffobjend <- result_paths[["cffobjend"]]

  # Add software dependencies.
  if (dependencies) {
    instpack <- as.character(installed.packages()[, "Package"])
    deps <- get_dependencies(desc_path, instpack)

    cffobjend$references <- unique(c(cffobjend$references, deps))
  }

  # Add additional keys using internals from `cff_modify()`.
  cffobjend <- modify_cff(cffobjend, keys, "keys", call = error_call)

  # Order keys.
  cffobjend <- cffobjend[cff_schema_keys()]

  # Enhance author information.
  if (!is.null(cffobjend$`preferred-citation`)) {
    cffobjend$`preferred-citation`$authors <- enhance_pref_authors(cffobjend)
  }
  cffobjend <- as_cff(cffobjend)
  cffobjend
}

#' Build a `cff` object and locate its `DESCRIPTION` file
#'
#' Merge the metadata from `DESCRIPTION` and `CITATION` when available. The
#' keys and dependencies are added later by `cff_create()`.
#'
#' @inheritParams cff_create
#' @param dependencies Not used.
#' @param hint_source The type of source, as returned by `cff_source_hint()`.
#' @param call The execution environment used to report errors.
#' @returns A list with `desc_path`, which is `NULL` when `x` is a `cff` object,
#'   and `cffobjend`, a `cff` object.
#' @noRd
build_cff_and_paths <- function(
  x,
  cff_version = "1.2.0",
  gh_keywords = TRUE,
  dependencies = TRUE,
  authors_roles = c("aut", "cre"),
  hint_source,
  call = environment()
) {
  collect_list <- list(desc_path = NULL, cffobjend = NULL)

  # Return `x` when it is already a `cff` object.
  if (is_cff(x)) {
    # Ensure it uses the requested CFF version.
    cffobj <- as_cff(as.list(x))
    cffobj["cff-version"] <- cff_version

    collect_list$cffobjend <- cffobj
    return(collect_list)
  }

  # Get information from DESCRIPTION.
  desc_path <- cff_description_path(x, hint_source)

  if (is.null(file_path_or_null(desc_path))) {
    cli::cli_abort(
      c(
        "No {.file DESCRIPTION} file found for {.arg x}.",
        "i" = paste(
          "Supply an installed package name or a {.file DESCRIPTION} file,",
          "or run the function from a package directory."
        )
      ),
      call = call
    )
  }

  cffobj <- cff_read_description(
    desc_path,
    cff_version,
    gh_keywords = gh_keywords,
    authors_roles = authors_roles
  )

  cit_path <- cff_citation_path(x, hint_source)
  cit_path <- file_path_or_null(cit_path[1])

  if (!is.null(cit_path)) {
    citobj <- cff_safe_read_citation(desc_path, cit_path)
    citobj <- unique(citobj)
    # Merge `DESCRIPTION` and `CITATION`.
    cffobj <- merge_desc_cit(cffobj, citobj)
  }

  collect_list$desc_path <- desc_path
  collect_list$cffobjend <- cffobj

  collect_list
}

cff_source_hint <- function(x) {
  # The working directory case comes from `cff_write()` and in-development use.
  if (identical(getwd(), x)) {
    return("indev")
  }

  detect_x_source(x)
}

abort_invalid_cff_source <- function(hint_source, call = environment()) {
  valid_sources <- c("indev", "cff_obj", "package", "description")
  if (hint_source %in% valid_sources) {
    return(invisible(NULL))
  }

  msg_hint <- switch(
    hint_source,
    "dontknow" = paste0(
      "If it is a package, ",
      "you may need to install it with ",
      "{.fn utils::install.packages}."
    ),
    "bib" = "Try {.fn cffr::cff_read}."
  )

  cli::cli_abort(
    c("{.arg x} is not a supported source.", "i" = msg_hint),
    call = call
  )
}

cff_description_path <- function(x, hint_source) {
  switch(
    hint_source,
    "indev" = file.path(getwd(), "DESCRIPTION"),
    "description" = x,
    "package" = system.file("DESCRIPTION", package = x)
  )
}

cff_citation_path <- function(x, hint_source) {
  switch(
    hint_source,
    "indev" = file.path(getwd(), "inst/CITATION"),
    "description" = cff_citation_from_description(x),
    "package" = system.file("CITATION", package = x)
  )
}

cff_citation_from_description <- function(x) {
  cit1 <- file.path(dirname(x), "inst/CITATION")
  cit2 <- file.path(dirname(x), "CITATION")

  c(file_path_or_null(cit1), file_path_or_null(cit2))[1]
}
