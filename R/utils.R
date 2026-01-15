# Defines a default value for NULL objects. A classic helper.
`%||%` <- function(x, y) {
  if (is.null(x)) y else x
}

# A simple helper to sanitize names for use as valid R function arguments.
# This prevents errors if an API parameter is named 'for' or 'if', for example.
.sanitize_name <- function(name) {
  make.names(name, unique = FALSE)
}

#' Change (add) default arguments of a generated function
#' @param fun A function (e.g., an operation function).
#' @param ... Named defaults to inject into `formals(fun)`.
#' @return A modified function with updated defaults.
#' @export
oa3_set_default_args <- function(fun, ...) {
  stopifnot(is.function(fun))
  dots <- list(...)
  fml <- formals(fun)
  for (nm in names(dots)) {
    if (!nm %in% names(fml)) {
      next
    }
    fml[[nm]] <- dots[[nm]]
  }
  formals(fun) <- fml
  fun
}

#' Change default arguments (list variant)
#' @param fun A function.
#' @param args Named list of defaults.
#' @export
oa3_set_default_args_list <- function(fun, args) {
  do.call(oa3_set_default_args, c(list(fun), args))
}

#' Change default arguments (from call)
#' @param fun A function.
#' @param call A call like `alist(.server="...")` or `quote(list(.server="..."))`.
#' @export
oa3_set_default_args_call <- function(fun, call) {
  stopifnot(is.call(call) || is.language(call))
  args <- eval(call, parent.frame())
  oa3_set_default_args_list(fun, args)
}

#' Build a URL for an operation without performing it
#' @param op Either an `oa3_operation` function or an `httr2_request`.
#' @param ... If `op` is a function, arguments to build the request; you can pass `.server`, query args, etc.
#' @return A character URL.
#' @export
oa3_build_url <- function(op, ...) {
  if (inherits(op, "oa3_operation")) {
    req <- op(..., .build_only = TRUE)
    return(httr2::url_build(req$url))
  }
  if (inherits(op, "httr2_request")) {
    return(httr2::url_build(op$url))
  }
  stop("`op` must be an oa3_operation or httr2_request.", call. = FALSE)
}

# --- Built-in response handler helpers (rapiclient-like) --------------------

#' Return parsed content or `stop()` on HTTP error
#' @param resp httr2_response
#' @export
oa3_content_or_stop <- function(resp) {
  httr2::resp_check_status(resp)
  if (.oa3_is_json(resp)) {
    httr2::resp_body_json(resp)
  } else {
    httr2::resp_body_string(resp)
  }
}

#' Return parsed content or `warning()` on HTTP error
#' @param resp httr2_response
#' @export
oa3_content_or_warning <- function(resp) {
  if (httr2::resp_status(resp) >= 400L) {
    warning(sprintf(
      "HTTP %s: %s",
      httr2::resp_status(resp),
      httr2::resp_status_desc(resp)
    ))
  }
  if (.oa3_is_json(resp)) {
    httr2::resp_body_json(resp)
  } else {
    httr2::resp_body_string(resp)
  }
}

#' Return parsed content or `message()` on HTTP error
#' @param resp httr2_response
#' @export
oa3_content_or_message <- function(resp) {
  if (httr2::resp_status(resp) >= 400L) {
    message(sprintf(
      "HTTP %s: %s",
      httr2::resp_status(resp),
      httr2::resp_status_desc(resp)
    ))
  }
  if (.oa3_is_json(resp)) {
    httr2::resp_body_json(resp)
  } else {
    httr2::resp_body_string(resp)
  }
}

.oa3_is_json <- function(resp) {
  ct <- httr2::resp_content_type(resp)
  isTRUE(startsWith(tolower(ct %||% ""), "application/json")) ||
    grepl("\\+json", ct %||% "", ignore.case = TRUE)
}

# --- Reference Resolution ---

#' Resolve internal OpenAPI references
#'
#' @param x The object to traverse (list or atomic).
#' @param root The root document (for looking up absolute pointers).
#' @param visited A character vector of visited references to prevent infinite recursion.
#' @noRd
.resolve_refs <- function(x, root, visited = character()) {
  if (!is.list(x)) return(x)

  # Check if this node is a reference
  if (length(names(x)) == 1 && "$ref" %in% names(x) && is.character(x[["$ref"]])) {
    ref <- x[["$ref"]]
    
    # Handle internal references only
    if (startsWith(ref, "#/")) {
      # Cycle detection: if we have seen this ref in the current stack, stop.
      if (ref %in% visited) {
        # Return the ref object as-is (or could define a specific class/sentinel)
        return(x)
      }
      
      # Resolve the pointer
      target <- tryCatch(
        .get_by_json_pointer(root, ref),
        error = function(e) {
            cli::cli_warn("Failed to resolve reference {.val {ref}}: {e$message}")
            return(NULL) 
        }
      )
      
      if (is.null(target)) return(x) # Keep original if resolution fails

      # Recurse into the resolved target (it might contain more refs)
      # We add the current ref to 'visited' for this branch
      return(.resolve_refs(target, root, visited = c(visited, ref)))
    }
  }

  # Recurse into children
  lapply(x, .resolve_refs, root = root, visited = visited)
}

#' Retrieve object by JSON Pointer (RFC 6901)
#' 
#' @param obj The root object.
#' @param ptr The JSON pointer string (e.g., "#/components/schemas/User").
#' @noRd
.get_by_json_pointer <- function(obj, ptr) {
  if (ptr == "" || ptr == "#") return(obj)
  
  # Remove leading #
  if (startsWith(ptr, "#")) ptr <- substring(ptr, 2)
  # Remove leading /
  if (startsWith(ptr, "/")) ptr <- substring(ptr, 2)
  
  parts <- strsplit(ptr, "/")[[1]]
  
  # Decode ~1 to / and ~0 to ~ (RFC 6901)
  parts <- gsub("~1", "/", parts)
  parts <- gsub("~0", "~", parts)
  
  current <- obj
  for (part in parts) {
    if (is.list(current)) {
      if (part %in% names(current)) {
        current <- current[[part]]
      } else if (!is.na(suppressWarnings(as.integer(part)))) {
         # Handle array indices if the list is unnamed or mixed
         idx <- as.integer(part) + 1 # R is 1-based
         if (idx <= length(current)) {
           current <- current[[idx]]
         } else {
           stop("Index '", part, "' out of bounds.")
         }
      } else {
        stop("Property '", part, "' not found.")
      }
    } else {
      stop("Cannot traverse into non-list object at '", part, "'.")
    }
  }
  current
}
