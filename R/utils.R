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
