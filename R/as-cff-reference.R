#' Convert a `bibentry` object to a list of CFF references
#'
#' Duplicate entries are removed. This is the workhorse of `as_cff.bibentry()`.
#'
#' @param x A `bibentry` object.
#' @returns An unclassed list with one element per entry. See
#'   `make_cff_reference()`.
#' @noRd
as_cff_reference <- function(x) {
  # Always require an unnamed bibentry.
  bib <- unname(x)
  if (anyDuplicated(bib) > 0) {
    cli::cli_alert_info("Removing duplicate {.cls bibentry} objects.")
    bib <- unique(bib)
  }

  # Always return a list.
  the_list <- lapply(bib, make_cff_reference)
  the_list
}

#' Convert a single `bibentry` to the keys of a CFF reference
#'
#' @param bib A `bibentry` object with one entry.
#' @returns A named list with valid `definitions.reference` keys, or `NULL` when
#'   the entry has no title.
#' @noRd
make_cff_reference <- function(bib) {
  # Get BibTeX entry ----
  cit_list <- get_bibtex_entry(bib)

  ## If there is no title (case of some Misc), return `NULL`.
  if (!("title" %in% names(cit_list))) {
    entry <- capture.output(print(bib, bibtex = FALSE))
    entry <- as.character(entry)

    cli::cli_alert_warning("Entry {.val {entry}} has no title. Skipping.")

    return(NULL)
  }

  # Get BibTeX fields ----
  field_list <- get_bibtex_fields(cit_list)
  # In VGAM, the title is a vector.
  field_list$title <- clean_str(field_list$title)

  ## Handle collection types ----
  field_list <- add_bibtex_coltype(field_list)

  ## Add conference ----
  field_list <- add_conference(field_list)

  # Create BibTeX to CFF institution logic ----
  field_list <- get_bibtex_inst(field_list)

  # Coerce persons ----
  # Special case: authors.
  # Some keys do not strictly require authors, so create one for CFF.
  # https://github.com/citation-file-format/citation-file-format/blob/main/
  # (cont) schema-guide.md#how-to-deal-with-unknown-individual-authors

  if (is.null(field_list$authors)) {
    field_list$authors <- person(family = "anonymous")
  }

  ## Authors ----
  get_all_authors <- as_cff_person(field_list$authors)
  field_list$authors <- unique(get_all_authors)

  ## Other persons ----
  get_other_persons <- get_bibtex_other_pers(field_list)

  # Keep order here for later use.
  init_ord <- names(field_list)

  cit_list <- c(
    field_list[!names(field_list) %in% names(get_other_persons)],
    get_other_persons
  )

  # Building blocks ----

  # Fallback for year and month: use date-published ----
  cit_list <- fallback_dates(cit_list)

  ## DOI ----
  bb_doi <- get_bibtex_doi(cit_list)
  cit_list$doi <- bb_doi$doi

  ### Identifiers ----
  if (!is.null(bb_doi$identifiers)) {
    cit_list$identifiers <- bb_doi$identifiers
  }

  ## URL ----
  bb_url <- get_bibtex_url(cit_list)
  cit_list$url <- bb_url$url

  ### Final identifiers ----
  # Identifiers (additional DOIs and URLs).
  if (!is.null(bb_url$identifiers)) {
    cit_list$identifiers <- append(cit_list$identifiers, bb_url$identifiers)
  }

  ## Add thesis type ----
  cit_list <- add_thesis(cit_list)

  ## Handle location ----
  cit_list <- add_address(cit_list)

  # Last step ----

  # Initial order, but starting with type, title and authors.
  final_order <- unique(c(
    "type",
    "title",
    "authors",
    init_ord,
    names(cit_list)
  ))

  cit_list <- cit_list[final_order]

  # Remove invalid names.
  validnames <- cff_schema_definitions_refs()
  cit_list <- cit_list[names(cit_list) %in% validnames]

  cit_list <- drop_null(cit_list)

  cit_list
}
