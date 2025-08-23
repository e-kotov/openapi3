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
    text # Fallback to plain text
  }
}


#' @export
print.oa3_operation <- function(x, ...) {
  def <- attr(x, "definition")

  # --- Header ---
  method <- toupper(def$method %||% "???")
  cat(
    .bold(paste0("<OpenAPI Operation: ", def$operationId, ">\n"))
  )
  cat(
    .bold(paste0("<Method: ", method, ">\n"))
  )

  if (!is.null(def$summary)) {
    .cat_wrapped(def$summary, indent = 0)
  }

  # --- Sort parameters: required first, then optional ---
  params <- def$parameters %||% list()
  required_params <- Filter(function(p) isTRUE(p$required), params)
  optional_params <- Filter(function(p) !isTRUE(p$required), params)

  # --- Helper to format a parameter line ---
  .print_param_details <- function(p) {
    schema <- p$schema %||% list()

    default_str <- ""
    if (!is.null(schema$default)) {
      # The default can be a list, so we format it nicely
      default_val <- paste(unlist(schema$default), collapse = ", ")
      default_str <- paste0(" (default: ", default_val, ")")
    }

    cat(sprintf(
      "  - %s <%s, %s>%s\n",
      .bold(p$name),
      schema$type %||% "any",
      p$`in`,
      default_str
    ))

    if (!is.null(p$description)) {
      # This line robustly handles multi-line descriptions from the YAML file.
      description <- paste(unlist(p$description), collapse = "\n")
      if (nchar(description) > 0) {
        .cat_wrapped(description)
      }
    }
    cat("\n")
  }

  # --- Print Required API Arguments ---
  cat(strrep("-", getOption("width", 80)), "\n")
  cat(.bold("Required API Arguments:\n\n"))
  if (length(required_params) == 0 && !isTRUE(def$requestBody$required)) {
    .cat_wrapped("(None)", indent = 2)
  } else {
    for (p in required_params) {
      .print_param_details(p)
    }
    if (isTRUE(def$requestBody$required)) {
      cat(sprintf("  - %s <object, requestBody>\n", .bold(".body")))
      if (!is.null(def$requestBody$description)) {
        description <- paste(
          unlist(def$requestBody$description),
          collapse = "\n"
        )
        .cat_wrapped(description)
      }
      cat("\n")
    }
  }

  # --- Print Optional API Arguments ---
  cat(strrep("-", getOption("width", 80)), "\n")
  cat(.bold("Optional API Arguments:\n\n"))
  has_optional_body <- !is.null(def$requestBody) &&
    !isTRUE(def$requestBody$required)
  if (length(optional_params) == 0 && !has_optional_body) {
    .cat_wrapped("(None)", indent = 2)
  } else {
    for (p in optional_params) {
      .print_param_details(p)
    }
    if (has_optional_body) {
      cat(sprintf("  - %s <object, requestBody>\n", .bold(".body")))
      if (!is.null(def$requestBody$description)) {
        description <- paste(
          unlist(def$requestBody$description),
          collapse = "\n"
        )
        .cat_wrapped(description)
      }
      cat("\n")
    }
  }

  # --- Print Control Arguments ---
  cat(strrep("-", getOption("width", 80)), "\n")
  cat(.bold("Control Arguments:\n\n"))

  control_docs <- .get_control_arg_docs()

  for (i in seq_along(control_docs)) {
    cat(sprintf("  - %s\n", .bold(names(control_docs)[i])))
    .cat_wrapped(control_docs[[i]])
    cat("\n")
  }

  invisible(x)
}

#' @export
print.oa3_operations <- function(x, ...) {
  # --- Header ---
  cat(.bold("<OpenAPI Client with"), length(x), .bold("operations>\n"))
  cat(strrep("-", getOption("width", 80)), "\n")
  cat(.bold("Available Operations:\n\n"))

  # --- Loop through and print each operation's summary ---
  for (op_name in names(x)) {
    def <- attr(x[[op_name]], "definition")
    method <- toupper(def$method %||% "???")

    # --- THE FIX ---
    # 1. Use the format: operationName <METHOD>
    # 2. Add a single newline at the end of the line.
    cat(sprintf("  - %s <%s>\n", .bold(op_name), method))
    # --- END FIX ---

    summary_text <- def$summary %||%
      def$description %||%
      "(No summary available)"

    # 3. Remove the extra cat("\n") that was causing the double-spacing.
    .cat_wrapped(summary_text, indent = 6)
  }

  invisible(x)
}

#' @export
print.oa3_schema_function <- function(x, ...) {
  schema_name <- attr(x, "schema_name")
  schema_def <- attr(x, "schema_def")

  # --- Header ---
  cat(
    .bold("<OpenAPI Schema Helper: "),
    .bold(schema_name),
    .bold("()>\n"),
    sep = ""
  )
  if (!is.null(schema_def$description)) {
    .cat_wrapped(schema_def$description, indent = 0)
  }
  cat(strrep("-", getOption("width", 80)), "\n")
  cat(.bold("Properties (Arguments):\n\n"))

  properties <- schema_def$properties %||% list()
  if (length(properties) == 0) {
    .cat_wrapped("(No properties defined)", indent = 2)
  } else {
    for (prop_name in names(properties)) {
      prop <- properties[[prop_name]]
      # Print property name and type
      cat(sprintf("  - %s <%s>\n", .bold(prop_name), prop$type %||% "any"))
      # Print property description
      if (!is.null(prop$description)) {
        .cat_wrapped(prop$description, indent = 6)
      }
      cat("\n") # Add spacing
    }
  }
  invisible(x)
}
