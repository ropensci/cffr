# Utilities for `as_cff_reference()`.

#' Extract and map BibTeX entries
#' @noRd
get_bibtex_entry <- function(bib) {
  # Unclass and manage entry type.
  # Extract type from BibTeX.
  init_type <- attr(unclass(bib)[[1]], "bibtype")
  init_type <- clean_str(tolower(init_type))

  cit_list <- drop_null(unclass(bib)[[1]])

  # Add fields.
  cit_list$bibtex_entry <- init_type

  # Manage type from BibTeX and convert to CFF.
  # This overwrites the BibTeX type field. This function does not handle it.
  cit_list$type <- switch(
    init_type,
    "article" = "article",
    "book" = "book",
    "booklet" = "pamphlet",
    "conference" = "conference-paper",
    "inbook" = "book",
    # "incollection" = ,
    "inproceedings" = "conference-paper",
    "manual" = "manual",
    "mastersthesis" = "thesis",
    "misc" = "generic",
    "phdthesis" = "thesis",
    "proceedings" = "proceedings",
    "techreport" = "report",
    "unpublished" = "unpublished",
    "generic"
  )

  # Check whether this is an inbook with booktitle (BibLaTeX style).
  if (all(init_type == "inbook", "booktitle" %in% names(cit_list))) {
    # Convert it to incollection.
    cit_list$bibtex_entry <- "incollection"
    cit_list$type <- "generic"
  }

  cit_list
}

#' Adapt field names from R citations and BibTeX to CFF
#' @noRd
get_bibtex_fields <- function(cit_list) {
  # Convert to lowercase.
  names(cit_list) <- tolower(names(cit_list))
  nm <- names(cit_list)
  # Standard BibTeX fields:
  # address annote author booktitle chapter crossref edition editor
  # howpublished institution journal key month note number organization pages
  # publisher school series title type year

  # No mapping needed (direct mapping).
  # edition journal month publisher title volume year

  # Mapped fields:
  # address author booktitle chapter editor howpublished note number pages
  # series

  nm[nm == "author"] <- "authors"
  # Create collection-title.
  # booktitle takes precedence over series.
  nm[nm == "booktitle"] <- "collection-title"
  if (!"collection-title" %in% nm) {
    nm[nm == "series"] <- "collection-title"
  }
  nm[nm == "chapter"] <- "section"
  nm[nm == "editor"] <- "editors"
  nm[nm == "howpublished"] <- "medium"
  nm[nm == "note"] <- "notes"
  nm[nm == "number"] <- "issue"
  nm[nm == "address"] <- "location"
  nm[nm == "pages"] <- "bibtex_pages" # This would be removed later

  # Get additional fields from BibLaTeX.
  nm[nm == "date"] <- "date-published"
  nm[nm == "file"] <- "filename"
  nm[nm == "issuetitle"] <- "issue-title"
  nm[nm == "translator"] <- "translators"
  nm[nm == "urldate"] <- "date-accessed"
  nm[nm == "pagetotal"] <- "pages"

  # Other BibLaTeX fields do not require mapping.
  # abstract, doi, isbn, issn, url, version

  # Keywords may be duplicated, so unify them.
  if ("keywords" %in% nm) {
    kwords <- unlist(cit_list[nm == "keywords"])
    kwords <- clean_str(paste(kwords, collapse = ", "))
    kwords <- unlist(strsplit(kwords, ",|;"))
    kwords <- unique(unlist(lapply(kwords, clean_str), use.names = FALSE))
    cit_list$keywords <- kwords
  }

  # Not mapped:
  # annote crossref key organization type
  #
  # Fields organization and type are handled in the main function.
  # key is a special field, handled separately.
  # Ignored fields: annote, crossref.

  names(cit_list) <- nm

  # Preserve a single keyword as a YAML sequence rather than a scalar.
  if (length(cit_list$keywords) == 1) {
    cit_list$keywords <- as.list(cit_list$keywords)
  }

  # Treat location ----

  loc <- cit_list$location

  if (!is.null(loc)) {
    cit_list$location <- loc
  }

  # Treat additional dates ----
  dpub <- bibtex_date_parts(cit_list$`date-published`, allow_partial = TRUE)
  cit_list$`date-published` <- dpub$date
  if (is.null(cit_list$year)) {
    cit_list$year <- dpub$year
  }
  if (is.null(cit_list$month)) {
    cit_list$month <- dpub$month
  }

  datacc <- bibtex_date_parts(cit_list$`date-accessed`)
  cit_list$`date-accessed` <- datacc$date

  # Treat pages.

  pages <- cit_list$bibtex_pages
  if (!is.null(pages)) {
    spl <- unlist(strsplit(pages, "--"))

    cit_list$start <- spl[1]

    if (length(spl) > 1) cit_list$end <- paste(spl[-1], collapse = "--")
  }

  cit_list
}

bibtex_date_parts <- function(x, allow_partial = FALSE) {
  value <- clean_str(x)
  result <- list(date = NULL, year = NULL, month = NULL)

  if (is.null(value)) {
    return(result)
  }

  full_date <- grepl(
    "^([0-9]{4}-[0-9]{2}-[0-9]{2}|[0-9]{4}/[0-9]{2}/[0-9]{2})$",
    value
  )
  if (full_date) {
    normalized <- gsub("/", "-", value, fixed = TRUE)
    parsed <- suppressWarnings(as.Date(normalized, format = "%Y-%m-%d"))
    if (!is.na(parsed)) {
      result$date <- as.character(parsed)
      return(result)
    }
  }

  if (allow_partial && grepl("^[0-9]{4}(-[0-9]{2})?$", value)) {
    parts <- strsplit(value, "-", fixed = TRUE)[[1]]
    month <- parts[2]
    if (is.na(month) || as.integer(month) %in% seq_len(12)) {
      result$year <- parts[1]
      result$month <- clean_str(month)
      return(result)
    }
  }

  result$date <- value
  result
}

#' Modify mapping of some organization fields from BibTeX to CFF
#' @noRd
get_bibtex_inst <- function(field_list) {
  # Initial values.
  bibtex_entry <- field_list$bibtex_entry
  to_replace <- switch(
    bibtex_entry,
    "mastersthesis" = "school",
    "phdthesis" = "school",
    "conference" = "organization",
    "inproceedings" = "organization",
    "manual" = "organization",
    "proceedings" = "organization",
    "institution"
  )

  if (
    to_replace == "institution" ||
      !to_replace %in% names(field_list) ||
      is.null(clean_str(field_list[[to_replace]]))
  ) {
    return(field_list)
  }

  # Prefer the entry-specific field over a generic BibTeX institution.
  nms <- names(field_list)
  field_list <- field_list[nms != "institution"]

  # Rename.
  nms2 <- names(field_list)
  nms2[nms2 == to_replace] <- "institution"
  names(field_list) <- nms2

  field_list
}

add_conference <- function(field_list) {
  bibtex_entry <- field_list$bibtex_entry

  if (bibtex_entry %in% c("conference", "inproceedings", "proceedings")) {
    field_list$conference <- field_list$`collection-title`
  }
  field_list
}

#' Add the `thesis-type` key to theses
#' @param cit_list A list with the fields of the entry, including
#'   `bibtex_entry`.
#' @returns The list, unchanged when the entry is not a thesis.
#' @noRd
add_thesis <- function(cit_list) {
  bibtex_entry <- cit_list$bibtex_entry
  if (!bibtex_entry %in% c("phdthesis", "mastersthesis")) {
    return(cit_list)
  }

  cit_list$`thesis-type` <- switch(
    bibtex_entry,
    phdthesis = "PhD Thesis",
    "Master's Thesis"
  )

  cit_list
}

add_address <- function(cit_list) {
  loc <- cit_list$location$name
  # Return early when no location is available.
  if (is.null(loc)) {
    return(cit_list)
  }

  # At this point, the value is in location. Check whether it should move.

  # Logic order.
  # 1. To conference
  # 2. To institution
  # 3. To publisher
  # Otherwise, leave it in location.

  nms <- names(cit_list)
  has_conf <- "conference" %in% nms
  has_inst <- "institution" %in% nms
  has_publish <- "publisher" %in% nms

  if (!any(has_conf, has_inst, has_publish)) {
    return(cit_list)
  }

  if (has_conf) {
    cit_list$conference$address <- loc
    cit_list$location <- NULL
  } else if (has_inst) {
    cit_list$institution$address <- loc
    cit_list$location <- NULL
  } else {
    cit_list$publisher$address <- loc
    cit_list$location <- NULL
  }

  cit_list
}

add_bibtex_coltype <- function(field_list) {
  # Add collection-type if applicable and rearrange fields.
  nms <- names(field_list)

  if (!"collection-title" %in% nms) {
    return(field_list)
  }

  # Create collection-type when collection-title is present.
  bibtex_type <- field_list$bibtex_entry

  coltype <- if (bibtex_type %in% c("book", "inbook")) {
    "book-series"
  } else {
    clean_str(gsub("^in", "", bibtex_type))
  }
  field_list$`collection-type` <- coltype

  # Rearrange fields to keep collection keys together.
  nm_first <- nms[seq(1, match("collection-title", nms))]

  nms_end <- unique(c(nm_first, "collection-type", nms))

  field_list <- field_list[nms_end]

  field_list
}

fallback_dates <- function(cit_list) {
  # Fallback for year and month: use date-published.
  if (is.null(cit_list$month) && !is.null(cit_list$`date-published`)) {
    cit_list$month <- format(as.Date(cit_list$`date-published`), "%m")
  }

  if (is.null(cit_list$year) && !is.null(cit_list$`date-published`)) {
    cit_list$year <- format(as.Date(cit_list$`date-published`), "%Y")
  }

  ## month ----
  cit_list$month <- get_bibtex_month(cit_list)

  cit_list
}

is_doi_url <- function(x) {
  grepl("^https?://(?:dx\\.)?doi\\.org/", x, ignore.case = TRUE, perl = TRUE)
}

is_cff_doi <- function(x) {
  grepl(
    "^10\\.\\d{4,9}(\\.\\d+)?/[A-Za-z0-9:/_;\\-\\.\\(\\)\\[\\]\\\\]+$",
    x,
    perl = TRUE
  )
}

get_bibtex_url_values <- function(cit_list) {
  urls <- unlist(cit_list[names(cit_list) == "url"], use.names = FALSE)
  urls <- unlist(strsplit(
    as.character(urls),
    "\\s*,\\s*(?=(?:https?|s?ftp)://)|\\s+(?=(?:https?|s?ftp)://)",
    perl = TRUE
  ))
  unique(as.character(urls[nzchar(urls)]))
}

#' Build the DOI field list.
#' @noRd
get_bibtex_doi <- function(cit_list) {
  dois <- unlist(cit_list[names(cit_list) == "doi"], use.names = FALSE)

  # Check URLs as well.
  url_for_doi <- get_bibtex_url_values(cit_list)
  dois <- c(dois, url_for_doi[is_doi_url(url_for_doi)])

  dois <- unlist(lapply(dois, function(x) {
    is_resolver <- is_doi_url(x)
    x <- sub(
      "^https?://(?:dx\\.)?doi\\.org/",
      "",
      x,
      ignore.case = TRUE,
      perl = TRUE
    )
    if (is_resolver) {
      x <- sub("[?#].*$", "", x)
    }
    x <- clean_str(x)
    if (is_resolver && !isTRUE(is_cff_doi(x))) {
      return(NULL)
    }
    x
  }))

  dois <- unique(as.character(dois))

  cff_identifier_fields(dois, key = "doi", type = "doi")
}

#' Build the month field.
#' @noRd
get_bibtex_month <- function(cit_list) {
  mnt <- clean_str(cit_list$month)

  if (is.null(mnt)) {
    return(NULL)
  }

  # If number.
  if (grepl("^\\d+$", mnt)) {
    # Return the value when it is a valid integer.
    mnt_num <- as.numeric(mnt)
    mnt_num <- mnt_num[mnt_num %in% seq(1, 12)]
    return(clean_str(mnt_num))
  }

  # Otherwise, transform.
  # Get month in lowercase.
  month <- clean_str(tolower(mnt))
  month <- substr(month, 1, 3)

  # Index on abbreviation.
  low_month <- tolower(month.abb)
  res <- seq(1, 12)[month == low_month]
  clean_str(res[1])
}

#' Build the URL field list.
#' @noRd
get_bibtex_url <- function(cit_list) {
  allurls <- get_bibtex_url_values(cit_list)
  allurls <- allurls[is_url(allurls)]
  cff_identifier_fields(allurls, key = "url", type = "url")
}

cff_identifier_fields <- function(values, key, type) {
  main_value <- unlist(values[1])
  identifiers <- lapply(values[-1], function(x) {
    list(type = type, value = clean_str(x))
  })

  if (length(identifiers) == 0) {
    identifiers <- NULL
  }

  c(
    stats::setNames(list(clean_str(main_value)), key),
    list(identifiers = identifiers)
  )
}

#' Build fields for additional people.
#' @noRd
get_bibtex_other_pers <- function(field_list) {
  others <- drop_null(field_list[other_persons()])

  # Select subsets.
  all_pers <- other_persons()
  toent <- other_persons_entity()
  toent_pers <- entity_person()

  toauto_end <- all_pers[!all_pers %in% c(toent, toent_pers)]
  toent_end <- toent[!toent %in% toent_pers]

  # As persons or entities using BibTeX.
  toentity_pers <- others[names(others) %in% toent_pers]
  toentity_pers <- lapply(toentity_pers, function(x) {
    if (inherits(x, "person")) {
      x <- format(x, include = c("given", "family"))
    }

    bibtex <- paste(x, collapse = " and ")
    end <- as_cff_person(bibtex)

    end
  })

  # If any field has multiple people, paste and collapse them.
  rest <- lapply(others, function(x) {
    if (length(x) > 1) {
      and <- paste(
        format(x, include = c("given", "family")),
        collapse = " and "
      )
      and
    } else if (inherits(x, "person")) {
      as_cff(x)
    } else {
      x
    }
  })

  # Entity.
  toentity <- rest[names(rest) %in% toent_end]
  toentity <- lapply(toentity, function(x) {
    if (inherits(x, "cff")) {
      return(unclass(unlist(x, recursive = FALSE)))
    }
    list(name = clean_str(x))
  })

  toperson <- rest[names(rest) %in% toauto_end]
  toperson <- lapply(toperson, as_cff_person)

  # Bind and reorder.
  other_list <- c(toentity, toperson, toentity_pers)
  other_list <- other_list[names(others)]

  other_list
}
