#' @rdname cff_class
#' @usage NULL
#'
#' @encoding UTF-8
#' @export
print.cff <- function(x, ...) {
  cat(yaml::as.yaml(x))
}

#' @rdname cff_class
#' @usage NULL
#'
#' @encoding UTF-8
#' @export
c.cff <- function(..., recursive = FALSE) {
  args <- list(...)
  args <- lapply(args, unclass)
  rval <- do.call("c", args)

  rval <- as.list(rval)
  # Reclassify.
  as_cff(rval)
}

# Used for prettier printing when extracting elements.

# Based on the `person` method.
# https://github.com/wch/r-source/blob/trunk/src/library/utils/R/citation.R

#' @rdname cff_class
#' @usage NULL
#'
#' @encoding UTF-8
#' @export
`[.cff_ref_lst` <- function(x, i) {
  rval <- unclass(x)[i]
  class(rval) <- class(x)
  rval
}

#' @rdname cff_class
#' @usage NULL
#'
#' @encoding UTF-8
#' @export
`[.cff_pers_lst` <- function(x, i) {
  rval <- unclass(x)[i]
  class(rval) <- class(x)
  rval
}

# nolint start
#' @rdname cff_class
#' @usage NULL
#'
#' @encoding UTF-8
#' @export
as.data.frame.cff <- function(x, row.names = NULL, optional = FALSE, ...) {
  # For better dispatching.
  x <- as_cff(as.list(x))

  ref_n <- names(x)

  df_l <- lapply(seq_along(x), function(y) {
    el <- x[[y]]
    nm <- cff_df_name(ref_n[y])

    if (nm == "preferred_citation") {
      return(as.data.frame(el, prefix = nm))
    }

    if (any(inherits(el, "cff_pers"), inherits(el, "cff_pers_lst"))) {
      return(as.data.frame(el, prefix = nm))
    }

    if (inherits(el, "cff_ref_lst")) {
      return(as.data.frame(el, prefix = nm))
    }

    if (length(el) > 1) {
      ltot <- length(el)
      df <- as.data.frame(matrix(el, nrow = 1))
      nm2 <- paste0(nm, ".", sprintf("%02d", seq_len(ltot) - 1))

      names(df) <- nm2
      return(df)
    }

    df <- as.data.frame(x[y])
    names(df) <- nm
    df
  })

  cff_df_bind(df_l, row.names = row.names, optional = optional, ...)
}

#' @rdname cff_class
#' @usage NULL
#'
#' @encoding UTF-8
#' @export
as.data.frame.cff_pers_lst <- function(
  x,
  row.names = NULL,
  optional = FALSE,
  ...,
  prefix = "person"
) {
  cff_df_indexed(x, prefix, row.names, optional, ...)
}

#' @rdname cff_class
#' @usage NULL
#'
#' @encoding UTF-8
#' @export
as.data.frame.cff_pers <- function(
  x,
  row.names = NULL,
  optional = FALSE,
  ...,
  prefix = NULL
) {
  # For better dispatching.
  x <- as_cff(as.list(x))

  vals <- unlist(x)
  nm <- cff_df_name(names(vals))
  amat <- matrix(vals, nrow = 1, ncol = length(vals))
  m <- as.data.frame(amat)

  nm <- cff_df_prefix(nm, prefix)

  names(m) <- nm
  m

  as.data.frame(m, row.names = row.names, optional = optional, ...)
}

#' @rdname cff_class
#' @usage NULL
#'
#' @encoding UTF-8
#' @export
as.data.frame.cff_ref_lst <- function(
  x,
  row.names = NULL,
  optional = FALSE,
  ...,
  prefix = "references"
) {
  cff_df_indexed(
    x,
    prefix,
    row.names,
    optional,
    ...,
    element_args = list(row.names = row.names, optional = optional),
    element_dots = TRUE
  )
}

#' @rdname cff_class
#' @usage NULL
#'
#' @encoding UTF-8
#' @export
as.data.frame.cff_ref <- function(
  x,
  row.names = NULL,
  optional = FALSE,
  ...,
  prefix = NULL
) {
  # For better dispatching.
  # cff_ref is similar to cff, so add only the cff class.
  x <- as_cff(as.list(x))
  class(x) <- "cff"

  the_df <- as.data.frame(x)

  if (!is.null(clean_str(prefix))) {
    names(the_df) <- paste0(prefix, ".", names(the_df))
  }

  the_df
}

cff_df_indexed <- function(
  x,
  prefix,
  row.names,
  optional,
  ...,
  element_args = list(),
  element_dots = FALSE
) {
  # For better dispatching.
  x <- as_cff(as.list(x))
  dots <- list(...)

  df_l <- lapply(seq_along(x), function(y) {
    element_prefix <- cff_df_index_prefix(prefix, y)
    args <- c(list(x[[y]], prefix = element_prefix), element_args)
    if (element_dots) {
      args <- c(args, dots)
    }
    do.call(as.data.frame, args)
  })

  args <- c(list(df_l = df_l, row.names = row.names, optional = optional), dots)
  do.call(cff_df_bind, args)
}

cff_df_bind <- function(df_l, row.names = NULL, optional = FALSE, ...) {
  the_df <- do.call(cbind, df_l)
  as.data.frame(the_df, row.names = row.names, optional = optional, ...)
}

cff_df_index_prefix <- function(prefix, index) {
  paste0(prefix, ".", sprintf("%02d", index - 1))
}

cff_df_prefix <- function(nm, prefix) {
  if (!is.null(clean_str(prefix))) {
    return(paste0(prefix, ".", nm))
  }

  nm
}

cff_df_name <- function(nm) {
  gsub("-", "_", nm, fixed = TRUE)
}
# nolint end

#' @rdname cff_class
#' @usage NULL
#'
#' @encoding UTF-8
#' @export
head.cff <- function(x, n = 6L, ...) {
  as_cff(NextMethod())
}

#' @rdname cff_class
#' @usage NULL
#'
#' @encoding UTF-8
#' @export
tail.cff <- function(x, n = 6L, ...) {
  as_cff(NextMethod())
}

#' @rdname cff_class
#' @usage NULL
#'
#' @encoding UTF-8
#' @export
as.list.cff <- function(x, ...) {
  xl <- rapply(
    x,
    function(x) {
      if (is.list(x) || length(x) > 1) {
        return(unclass(x))
      }
      unclass(x)
    },
    how = "list"
  )

  as.list(xl)
}

#' @rdname cff_class
#' @usage NULL
#'
#' @encoding UTF-8
#' @export
toBibtex.cff <- function(
  object,
  ...,
  what = c("preferred", "references", "all")
) {
  toBibtex(as_bibentry(object, what = what), ...)
}

#' @rdname cff_class
#' @usage NULL
#'
#' @encoding UTF-8
#' @export
toBibtex.cff_ref_lst <- function(object, ...) {
  toBibtex(as_bibentry(object), ...)
}

#' @rdname cff_class
#' @usage NULL
#'
#' @encoding UTF-8
#' @export
toBibtex.cff_ref <- function(object, ...) {
  toBibtex(as_bibentry(object), ...)
}

#' @rdname cff_class
#' @usage NULL
#'
#' @encoding UTF-8
#' @export
toBibtex.cff_pers_lst <- function(object, ...) {
  toBibtex(as.person(object), ...)
}

#' @rdname cff_class
#' @usage NULL
#'
#' @encoding UTF-8
#' @export
toBibtex.cff_pers <- function(object, ...) {
  toBibtex(as.person(object), ...)
}

#' @rdname cff_class
#' @usage NULL
#'
#' @encoding UTF-8
#' @export
as.person.cff_pers <- function(x) {
  # Wrap in a list to dispatch to the next method.
  x_l <- list(as.list(x))
  as.person(as_cff(x_l))
}

#' @rdname cff_class
#' @usage NULL
#'
#' @encoding UTF-8
#' @export
as.person.cff_pers_lst <- function(x) {
  pers <- lapply(x, make_r_person)

  # Inform if not all were extracted.
  if (!all(lengths(pers) > 0)) {
    cli::cli_alert_warning(paste0(
      "Cannot create {sum(lengths(pers) == 0)} {.cls person} ",
      "object{?s} from {.arg x}."
    ))
  }
  end <- do.call(c, pers)
  if (anyDuplicated(end) > 0) {
    cli::cli_alert_info("Removing duplicate {.cls person} objects.")
    end <- end[!duplicated(end)]
  }
  end
}

# Unimplemented `as.person()` methods ----

#' @rdname cff_class
#' @usage NULL
#'
#' @encoding UTF-8
#' @export
as.person.cff <- function(x) {
  cli::cli_abort("The {.fn as.person.cff} method is not implemented yet.")
}

#' @rdname cff_class
#' @usage NULL
#'
#' @encoding UTF-8
#' @export
as.person.cff_ref <- function(x) {
  cli::cli_abort("The {.fn as.person.cff_ref} method is not implemented yet.")
}

#' @rdname cff_class
#' @usage NULL
#'
#' @encoding UTF-8
#' @export
as.person.cff_ref_lst <- function(x) {
  cli::cli_abort(
    "The {.fn as.person.cff_ref_lst} method is not implemented yet."
  )
}
