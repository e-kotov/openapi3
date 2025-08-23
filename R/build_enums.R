#' Build a tab-completion-friendly registry of enum values
#'
#' @param api An `oa3_api` from `oa3_read_api()`.
#' @return An object of class `oa3_enums` where each item is an environment
#'   whose names are enum constants and whose values are those same strings.
#'   Use `$` to discover choices, e.g., oa3_enums$RentalFormFactor$BICYCLE
#' @export
oa3_build_enums <- function(api) {
  if (!inherits(api, "oa3_api")) {
    stop("Input must be an 'oa3_api' object.", call. = FALSE)
  }
  schemas <- api$components$schemas %||% list()
  reg <- new.env(parent = emptyenv())

  # helper to resolve allOf and $ref (minimal)
  .resolve <- function(s) {
    if (is.null(s)) {
      return(list())
    }
    if (!is.null(s$`$ref`)) {
      ref <- sub("^#/", "", s$`$ref`)
      parts <- strsplit(ref, "/", fixed = TRUE)[[1]]
      obj <- api
      for (p in parts) {
        obj <- obj[[p]]
      }
      return(obj %||% s)
    }
    if (!is.null(s$allOf)) {
      out <- list()
      for (it in s$allOf) {
        it <- .resolve(it)
        out$enum <- out$enum %||% it$enum
        out$properties <- c(
          out$properties %||% list(),
          it$properties %||% list()
        )
      }
      s$enum <- s$enum %||% out$enum
      s$properties <- s$properties %||% out$properties
    }
    s
  }

  for (nm in names(schemas)) {
    sch <- .resolve(schemas[[nm]])
    if (!is.null(sch$enum)) {
      e <- new.env(parent = emptyenv())
      for (val in unlist(sch$enum, use.names = FALSE)) {
        assign(val, as.character(val), envir = e)
      }
      attr(e, "enum_name") <- nm
      class(e) <- c("oa3_enum_group", "environment")
      assign(nm, e, envir = reg)
    }
  }
  class(reg) <- "oa3_enums"
  reg
}

#' @export
print.oa3_enums <- function(x, ...) {
  cat(.bold("<OpenAPI Enums Registry>\n"))
  cat(strrep("-", getOption("width", 80)), "\n")
  n <- length(ls(x))
  cat(.bold("Enum groups:"), n, "\n\n")
  for (g in ls(x)) {
    e <- get(g, envir = x)
    vals <- ls(e)
    cat(sprintf(" - %s (%d): ", .bold(g), length(vals)))
    .cat_wrapped(paste(vals, collapse = ", "), indent = 4)
  }
  invisible(x)
}

#' @export
print.oa3_enum_group <- function(x, ...) {
  nm <- attr(x, "enum_name") %||% "(unknown)"
  cat(.bold("<Enum: "), .bold(nm), .bold(">\n"), sep = "")
  .cat_wrapped(paste(ls(x), collapse = ", "), indent = 2)
  invisible(x)
}
