#' Build helper functions for complex GET parameters
#'
#' @description
#' Scans the OpenAPI specification for GET parameters that have complex, structured
#' formats defined in their description field. It then auto-generates R helper
#' functions to make constructing these parameter strings simple and error-free.
#'
#' @param api An `oa3_api` object from `oa3_read_api()`.
#' @return A named list of helper functions with class `oa3_helpers`.
oa3_build_helpers <- function(api) {
  helpers <- list()

  # -- tiny utils ------------------------------------------------------------
  .desc_text <- function(x) paste(unlist(x), collapse = "\n")
  .extract_backticked <- function(text) {
    if (!nzchar(text)) {
      return(NULL)
    }
    m <- regexpr("`([^`]+)`", text)
    if (m[1L] == -1) {
      return(NULL)
    }
    s <- gsub("`", "", regmatches(text, m)[1L], fixed = TRUE)
    s <- sub("\\\\$", "", s) # trim YAML-escaped backticks
    trimws(s)
  }
  .is_numeric_example <- function(s) grepl("^\\s*[0-9.,;\\s]+\\s*$", s)
  .is_enumish <- function(tokens) {
    length(tokens) > 0 && all(grepl("^[A-Z0-9_]+$", tokens))
  }

  # deref a local JSON Pointer like "#/components/schemas/Name"
  .deref <- function(ref) {
    if (!is.character(ref) || !length(ref)) {
      return(NULL)
    }
    if (!startsWith(ref, "#/")) {
      return(NULL)
    }
    parts <- strsplit(sub("^#/", "", ref), "/", fixed = TRUE)[[1]]
    obj <- api
    for (p in parts) {
      obj <- obj[[p]]
    }
    obj
  }

  # resolve schema (follow one level of $ref)
  .resolve_schema <- function(s) {
    if (is.null(s)) {
      return(list())
    }
    if (!is.null(s$`$ref`)) {
      return(.deref(s$`$ref`) %||% s)
    }
    s
  }

  # get allowed enums from schema or items (following $ref where needed)
  .get_allowed_enum <- function(schema) {
    s <- .resolve_schema(schema)
    if (!is.null(s$enum)) {
      return(unlist(s$enum, use.names = FALSE))
    }
    if (identical(s$type, "array")) {
      items <- .resolve_schema(s$items)
      if (!is.null(items$enum)) return(unlist(items$enum, use.names = FALSE))
    }
    NULL
  }

  .collapse_delim <- function(p) {
    style <- p$style %||% "form"
    explode <- p$explode %||% TRUE
    if (isTRUE(explode)) {
      return(NULL)
    } # repeated keys; httr2 can handle
    if (identical(style, "pipeDelimited")) {
      return("|")
    }
    if (identical(style, "spaceDelimited")) {
      return(" ")
    }
    "," # default for form+explode=FALSE
  }

  .parse_tuple_format <- function(fmt) {
    delim <- if (grepl(";", fmt)) ";" else ","
    opt_inner <- regmatches(fmt, gregexpr("\\[(.*?)\\]", fmt))[[1]]
    opt_inner <- gsub("^\\[|\\]$", "", opt_inner)

    req_fmt <- gsub("\\[(.*?)\\]", "", fmt)
    split_clean <- function(x) {
      x <- gsub("[()]", "", x)
      toks <- trimws(unlist(strsplit(x, delim, fixed = FALSE)))
      toks[nzchar(toks)]
    }
    req_tokens <- split_clean(req_fmt)
    opt_tokens <- split_clean(paste(opt_inner, collapse = delim))
    list(
      tokens = c(req_tokens, opt_tokens),
      optional_flags = c(
        rep(FALSE, length(req_tokens)),
        rep(TRUE, length(opt_tokens))
      ),
      delim = delim
    )
  }

  .sanitize_arg <- function(x) {
    x <- gsub("\\[|\\]", "", x)
    x <- gsub("[^A-Za-z0-9_]", "_", x)
    x <- sub("^[^A-Za-z_]+", "", x)
    if (!nzchar(x)) {
      x <- "x"
    }
    x
  }

  .make_joiner_helper <- function(
    name,
    delim = ",",
    allowed = NULL,
    enum_name = NULL
  ) {
    if (!is.null(allowed)) {
      allowed <- as.character(allowed)
      fn <- (function(allowed, nm, delim) {
        function(values) {
          values <- as.character(unlist(values, use.names = FALSE))
          bad <- setdiff(values, allowed)
          if (length(bad)) {
            stop(
              sprintf(
                "Invalid value(s) for %s: %s. Allowed: %s",
                nm,
                paste(bad, collapse = ", "),
                paste(allowed, collapse = ", ")
              ),
              call. = FALSE
            )
          }
          paste(values, collapse = delim)
        }
      })(allowed, name, delim)
    } else {
      fn <- (function(delim) {
        function(values) {
          values <- unlist(values, use.names = FALSE)
          paste(values, collapse = delim)
        }
      })(delim)
    }
    attr(fn, "helper_name") <- name
    attr(fn, "allowed") <- allowed
    attr(fn, "enum_name") <- enum_name
    class(fn) <- c("oa3_helper", class(fn))
    fn
  }

  .make_tuple_helper <- function(name, tuple_info) {
    args <- Map(
      function(tok, opt) {
        nm <- .sanitize_arg(tok)
        if (opt) sprintf("%s = NULL", nm) else nm
      },
      tuple_info$tokens,
      tuple_info$optional_flags
    )
    sig <- paste(unlist(args), collapse = ", ")
    arg_order <- paste(
      sprintf('"%s"', vapply(tuple_info$tokens, .sanitize_arg, "")),
      collapse = ", "
    )
    code <- sprintf(
      "function(%s) {
       vals <- as.list(environment())[c(%s)]
       vals <- Filter(Negate(is.null), vals)
       paste(unlist(vals), collapse = '%s')
     }",
      sig,
      arg_order,
      tuple_info$delim
    )
    fn <- eval(parse(text = code), envir = baseenv())
    attr(fn, "helper_name") <- name
    attr(fn, "allowed") <- NULL
    attr(fn, "enum_name") <- NULL
    attr(fn, "tuple_tokens") <- vapply(tuple_info$tokens, .sanitize_arg, "")
    attr(fn, "tuple_optional") <- tuple_info$optional_flags
    attr(fn, "tuple_delim") <- tuple_info$delim
    class(fn) <- c("oa3_helper", class(fn))
    fn
  }

  # -- walk the spec ---------------------------------------------------------
  for (path_item in api$paths) {
    for (method in path_item) {
      if (is.null(method$parameters)) {
        next
      }
      for (param in method$parameters) {
        if (!identical(param$`in`, "query") && !identical(param$`in`, "path")) {
          next
        }
        helper_name <- paste0("as_", param$name)

        # (A) Schema-driven array helpers (now $ref-aware, with enum validation)
        p_schema <- param$schema %||% list()
        if (identical((.resolve_schema(p_schema))$type, "array")) {
          delim <- .collapse_delim(param)
          if (!is.null(delim)) {
            allowed <- .get_allowed_enum(p_schema)
            enum_name <- NULL
            items <- (.resolve_schema((.resolve_schema(p_schema))$items))
            if (!is.null(items$`$ref`)) {
              enum_name <- basename(items$`$ref`)
            }
            helpers[[helper_name]] <- .make_joiner_helper(
              helper_name,
              delim = delim,
              allowed = allowed,
              enum_name = enum_name
            )
            next
          }
        }

        # (B) Description-driven formats
        desc <- .desc_text(param$description %||% "")
        fmt <- .extract_backticked(desc)
        if (is.null(fmt) || !nzchar(fmt)) {
          next
        }
        if (.is_numeric_example(fmt)) {
          next
        }

        # enum-like example -> prefer schema enums if present
        tokens <- trimws(unlist(strsplit(fmt, "[,;]")))
        if (.is_enumish(tokens)) {
          allowed <- .get_allowed_enum(p_schema) %||% unique(tokens)
          enum_name <- NULL
          items <- (.resolve_schema((.resolve_schema(p_schema))$items))
          if (!is.null(items$`$ref`)) {
            enum_name <- basename(items$`$ref`)
          }
          # NEW: compute delimiter from the example text
          delim_ex <- if (grepl(";", fmt)) ";" else ","
          helpers[[helper_name]] <- .make_joiner_helper(
            helper_name,
            delim = delim_ex,
            allowed = allowed,
            enum_name = enum_name
          )
          next
        }

        if (startsWith(fmt, "{")) {
          arg_names <- regmatches(fmt, gregexpr("\"([a-zA-Z0-9_]+)\":", fmt))[[
            1
          ]]
          arg_names <- gsub("[\":]", "", arg_names)
          sig <- paste(vapply(arg_names, .sanitize_arg, ""), collapse = ", ")
          code <- sprintf(
            "
            function(%s) {
              body_list <- as.list(environment())
              jsonlite::toJSON(Filter(Negate(is.null), body_list), auto_unbox = TRUE)
            }
          ",
            sig
          )
          helpers[[helper_name]] <- eval(parse(text = code), envir = baseenv())
          next
        }

        if (grepl(",|;", fmt)) {
          ti <- .parse_tuple_format(fmt)
          if (grepl(";", fmt) && grepl(",", fmt)) {
            code <- "
              function(items) {
                if (!is.list(items)) stop('Input must be a list (each element a vector).', call. = FALSE)
                parts <- vapply(items, function(x) paste(x, collapse = ','), character(1))
                paste(parts, collapse = ';')
              }
            "
            helpers[[helper_name]] <- eval(
              parse(text = code),
              envir = baseenv()
            )
          } else {
            helpers[[helper_name]] <- .make_tuple_helper(helper_name, ti)
          }
        }
      }
    }
  }

  class(helpers) <- "oa3_helpers"
  helpers
}
