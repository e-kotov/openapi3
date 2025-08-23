#' Generate helper functions for API schemas
#'
#' Reads the `components/schemas` section of the OpenAPI specification and
#' creates a helper R function for each defined schema. These functions make it
#' easy to construct the R list objects required for request bodies.
#'
#' @param api An `oa3_api` object from `oa3_read_api()`.
#'
#' @return A named list of functions with class `oa3_schemas`. Each function
#'   corresponds to a schema and has named arguments for the schema's properties.
#' @export
oa3_build_schemas <- function(api) {
  if (!inherits(api, "oa3_api")) {
    stop("Input must be an 'oa3_api' object.", call. = FALSE)
  }

  schemas <- api$components$schemas %||% list()

  if (length(schemas) == 0) {
    warning("No schemas found in api$components$schemas.", call. = FALSE)
    return(list())
  }

  # Create a function for each schema definition
  schema_funs <- lapply(names(schemas), function(name) {
    .create_schema_function(
      name,
      schemas[[name]],
      all_schemas = schemas,
      api = api
    )
  })
  names(schema_funs) <- names(schemas)

  class(schema_funs) <- "oa3_schemas"
  schema_funs
}

# --- Internal function to create a single schema helper ---

.create_schema_function <- function(schema_name, schema_def, all_schemas, api) {
  # Handle `allOf` composition (merge properties; keep enum if present)
  if (!is.null(schema_def$allOf)) {
    properties <- list()
    enum_vals <- NULL
    for (item in schema_def$allOf) {
      if (!is.null(item$`$ref`)) {
        ref_name <- basename(item$`$ref`)
        ref_schema <- all_schemas[[ref_name]]
        properties <- c(properties, ref_schema$properties %||% list())
        enum_vals <- enum_vals %||% ref_schema$enum
      } else {
        properties <- c(properties, item$properties %||% list())
        enum_vals <- enum_vals %||% item$enum
      }
    }
    schema_def$properties <- properties
    schema_def$enum <- schema_def$enum %||% enum_vals
  }

  # 1) ENUM-ONLY schema (e.g., type: string + enum: [...]) -> validator function
  if (
    (length(schema_def$properties %||% list()) == 0) &&
      !is.null(schema_def$enum)
  ) {
    allowed <- unlist(schema_def$enum, use.names = FALSE)
    fn <- local({
      allowed_vals <- allowed
      function(value) {
        if (missing(value)) {
          stop(
            sprintf(
              "Please supply a value for %s. Allowed: %s",
              schema_name,
              paste(allowed_vals, collapse = ", ")
            ),
            call. = FALSE
          )
        }
        if (!is.character(value)) {
          stop(
            sprintf(
              "%s must be a character (one of: %s).",
              schema_name,
              paste(allowed_vals, collapse = ", ")
            ),
            call. = FALSE
          )
        }
        bad <- setdiff(value, allowed_vals)
        if (length(bad)) {
          stop(
            sprintf(
              "Invalid %s value(s): %s. Allowed: %s",
              schema_name,
              paste(bad, collapse = ", "),
              paste(allowed_vals, collapse = ", ")
            ),
            call. = FALSE
          )
        }
        value
      }
    })
    attr(fn, "schema_name") <- schema_name
    attr(fn, "schema_def") <- schema_def
    class(fn) <- "oa3_schema_function"
    return(fn)
  }

  # 2) Object-like schema -> constructor with named args (previous behavior)
  prop_names <- names(schema_def$properties %||% list())
  fn_args <- stats::setNames(rep(list(NULL), length(prop_names)), prop_names)
  fn_body <- body(function() {
    all_args <- as.list(environment())
    Filter(Negate(is.null), all_args)
  })
  fn <- function() {}
  formals(fn) <- fn_args
  body(fn) <- fn_body
  attr(fn, "schema_name") <- schema_name
  attr(fn, "schema_def") <- schema_def
  class(fn) <- "oa3_schema_function"
  fn
}

#' @export
print.oa3_schemas <- function(x, ...) {
  cat(.bold("<OpenAPI Schemas with"), length(x), .bold("helpers>\n"))
  cat(strrep("-", getOption("width", 80)), "\n")
  cat(.bold("Available Schema Functions:\n\n"))

  for (schema_name in names(x)) {
    args <- paste(names(formals(x[[schema_name]])), collapse = ", ")
    cat(sprintf("  - %s(%s)\n", .bold(schema_name), args))
  }

  invisible(x)
}
