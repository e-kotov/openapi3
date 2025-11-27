# Helper function to print text with consistent, multi-line indentation.
.cat_wrapped <- function(text, indent = 6) {
  width <- getOption("width", 80)
  wrapped_lines <- strwrap(
    text,
    width = width,
    indent = indent,
    exdent = indent
  )
  cat(paste(wrapped_lines, collapse = "\n"), "\n")
}

# "Smart" helper to make text bold only in terminals that support it.
.bold <- function(text) {
  is_rstudio <- Sys.getenv("RSTUDIO") == "1"
  has_ansi_support <- Sys.getenv("TERM") %in%
    c("xterm-256color", "xterm") ||
    .Platform$OS.type == "unix"
  if (is_rstudio || has_ansi_support) {
    paste0("\033[1m", text, "\033[22m")
  } else {
    text
  }
}

#' @export
print.oa3_operation <- function(x, ...) {
  def <- attr(x, "definition")

  method <- toupper(def$method %||% "???")
  cat(.bold(paste0("<OpenAPI Operation: ", def$operationId, ">\n")))
  cat(.bold(paste0("<Method: ", method, ">\n")))
  if (!is.null(def$summary)) {
    .cat_wrapped(def$summary, indent = 0)
  }

  params <- def$parameters %||% list()
  required_params <- Filter(function(p) isTRUE(p$required), params)
  optional_params <- Filter(function(p) !isTRUE(p$required), params)

  .print_param_details <- function(p) {
    schema <- p$schema %||% list()
    default_str <- ""
    if (!is.null(schema$default)) {
      default_val <- paste(unlist(schema$default), collapse = ", ")
      default_str <- paste0(" (default: ", default_val, ")")
    }
    cat(sprintf(
      " - %s <%s, %s>%s\n",
      .bold(p$name),
      schema$type %||% "any",
      p$`in`,
      default_str
    ))
    if (!is.null(p$description)) {
      description <- paste(unlist(p$description), collapse = "\n")
      if (nchar(description) > 0) .cat_wrapped(description)
    }
    cat("\n")
  }

  # Body spec (requestBody fields)
  body_spec <- def$.__body_args_spec %||% list()
  body_req <- Filter(function(s) isTRUE(s$required), body_spec)
  body_opt <- Filter(function(s) !isTRUE(s$required), body_spec)

  cat(strrep("-", getOption("width", 80)), "\n")
  cat(.bold("Required API Arguments:\n\n"))
  if (
    length(required_params) == 0 &&
      !isTRUE(def$requestBody$required) &&
      length(body_req) == 0
  ) {
    .cat_wrapped("(None)", indent = 2)
  } else {
    for (p in required_params) {
      .print_param_details(p)
    }
    if (isTRUE(def$requestBody$required) || length(body_req)) {
      cat(sprintf(" - %s <object, requestBody>\n", .bold(".body")))
      if (!is.null(def$requestBody$description)) {
        description <- paste(
          unlist(def$requestBody$description),
          collapse = "\n"
        )
        .cat_wrapped(description)
      }
      if (length(body_req)) {
        cat(.bold("   Required fields:\n"))
        for (s in body_req) {
          cat(sprintf(
            "   * %s <%s>  (JSON: %s)\n",
            .bold(s$formal),
            s$type %||% "any",
            s$original
          ))
          if (nzchar(trimws(s$description))) {
            .cat_wrapped(s$description, indent = 6)
          }
        }
      }
      cat("\n")
    }
  }

  cat(strrep("-", getOption("width", 80)), "\n")
  cat(.bold("Optional API Arguments:\n\n"))
  has_optional_body <- !is.null(def$requestBody) &&
    !isTRUE(def$requestBody$required)
  if (
    length(optional_params) == 0 && !has_optional_body && length(body_opt) == 0
  ) {
    .cat_wrapped("(None)", indent = 2)
  } else {
    for (p in optional_params) {
      .print_param_details(p)
    }
    if (has_optional_body || length(body_opt)) {
      cat(sprintf(" - %s <object, requestBody>\n", .bold(".body")))
      if (!is.null(def$requestBody$description)) {
        description <- paste(
          unlist(def$requestBody$description),
          collapse = "\n"
        )
        .cat_wrapped(description)
      }
      if (length(body_opt)) {
        cat(.bold("   Optional fields:\n"))
        for (s in body_opt) {
          cat(sprintf(
            "   * %s <%s>  (JSON: %s)\n",
            .bold(s$formal),
            s$type %||% "any",
            s$original
          ))
          if (nzchar(trimws(s$description))) {
            .cat_wrapped(s$description, indent = 6)
          }
        }
      }
      cat("\n")
    }
  }

  cat(strrep("-", getOption("width", 80)), "\n")
  cat(.bold("Control Arguments:\n\n"))
  control_docs <- .get_control_arg_docs()
  for (i in seq_along(control_docs)) {
    cat(sprintf(" - %s\n", .bold(names(control_docs)[i])))
    .cat_wrapped(control_docs[[i]])
    cat("\n")
  }
  invisible(x)
}

#' @export
print.oa3_operations <- function(x, ...) {
  cat(.bold("<OpenAPI Client with"), length(x), .bold("operations>\n"))
  cat(strrep("-", getOption("width", 80)), "\n")
  cat(.bold("Available Operations:\n\n"))
  for (op_name in names(x)) {
    def <- attr(x[[op_name]], "definition")
    method <- toupper(def$method %||% "???")
    cat(sprintf(" - %s <%s>\n", .bold(op_name), method))
    summary_text <- def$summary %||%
      def$description %||%
      "(No summary available)"
    .cat_wrapped(summary_text, indent = 6)
  }
}

#' @export
print.oa3_schema_function <- function(x, ...) {
  schema_name <- attr(x, "schema_name")
  schema_def <- attr(x, "schema_def")
  cat(
    .bold("<OpenAPI Schema Helper: "),
    .bold(schema_name),
    .bold("()>\n"),
    sep = ""
  )
  if (!is.null(schema_def$description)) {
    .cat_wrapped(schema_def$description, indent = 0)
  }
  if (!is.null(schema_def$enum)) {
    cat(strrep("-", getOption("width", 80)), "\n")
    cat(.bold("Enum values:\n\n"))
    .cat_wrapped(paste(schema_def$enum, collapse = ", "), indent = 2)
    cat("\n")
  }
  cat(strrep("-", getOption("width", 80)), "\n")
  cat(.bold("Properties (Arguments):\n\n"))
  properties <- schema_def$properties %||% list()
  if (length(properties) == 0) {
    .cat_wrapped("(No properties defined)", indent = 2)
  } else {
    for (prop_name in names(properties)) {
      prop <- properties[[prop_name]]
      cat(sprintf(" - %s <%s>\n", .bold(prop_name), prop$type %||% "any"))
      if (!is.null(prop$description)) {
        .cat_wrapped(prop$description, indent = 6)
      }
      cat("\n")
    }
  }
  invisible(x)
}

#' Return allowed choices for an enum-aware helper (or NULL)
#' @param helper The helper object to inspect.
#' @export
oa3_choices <- function(helper) attr(helper, "allowed") %||% NULL

#' @export
print.oa3_helper <- function(x, ..., show_body = FALSE) {
  nm <- attr(x, "helper_name") %||% "<helper>"
  enum_name <- attr(x, "enum_name")
  allowed <- attr(x, "allowed")
  ttoks <- attr(x, "tuple_tokens")
  topt <- attr(x, "tuple_optional")
  tdelim <- attr(x, "tuple_delim")
  cat(.bold(sprintf("<Helper %s>\n", nm)))
  cat(strrep("-", getOption("width", 80)), "\n")
  if (!is.null(enum_name)) {
    cat(.bold("Enum: "), enum_name, "\n", sep = "")
  }
  if (!is.null(allowed)) {
    cat(.bold("Allowed values:\n"))
    .cat_wrapped(paste(allowed, collapse = ", "), indent = 2)
    cat("\n")
    ex <- paste(
      sprintf('"%s"', utils::head(allowed, min(3L, length(allowed)))),
      collapse = ", "
    )
    cat(.bold("Usage: "), sprintf("%s(values = c(%s))\n", nm, ex))
  } else if (!is.null(ttoks)) {
    display <- ifelse(topt, paste0("[", ttoks, "]"), ttoks)
    cat(
      .bold("Tuple format: "),
      paste(display, collapse = if (identical(tdelim, ";")) "; " else ", "),
      "\n",
      sep = ""
    )
    usage_sig <- paste(
      ifelse(topt, paste0(ttoks, " = NULL"), ttoks),
      collapse = ", "
    )
    cat(.bold("Usage: "), sprintf("%s(%s)\n", nm, usage_sig))
  }
  if (isTRUE(show_body)) {
    cat(strrep("-", getOption("width", 80)), "\n")
    print(unclass(x))
  }
  invisible(x)
}
