# This file provides a single source of truth for the documentation of the
# special control arguments used in all generated operation functions.

#' Internal: docs for control arguments
.get_control_arg_docs <- function() {
  list(
    ".body" = "A list or object to be sent as the request body. If NULL (the default), the body will be constructed from any other top-level arguments you provide.",
    ".return_as" = "A string specifying the return format. Defaults to 'list'. Options are 'list' for a parsed R list, 'raw' for the raw httr2_response object, or 'string' for the raw JSON string.",
    ".json_parser" = "A string specifying which parser to use when .return_as = 'list'. Defaults to 'RcppSimdJson' (faster) or 'jsonlite'. Beware that their output may differ slightly.",
    ".headers" = "A named list of extra HTTP headers to add to the request. If no 'Accept' header is provided anywhere, 'Accept: */*' will be sent by default.",
    ".auth" = "An authentication token or method (e.g., a bearer token string).",
    ".throttle_rate" = "A number to pass to `httr2::req_throttle()` to limit the rate of requests. For example, `15/60` means 15 requests per minute. This overrides any default rate set at client generation time.",
    ".build_only" = "A logical. If TRUE, the function will build and return the httr2_request object without performing it. Defaults to FALSE.",
    ".server" = "A string to override the base URL for this specific request. If provided, it will be used instead of the default server URL.",
    ".referer" = "A string to set the Referer HTTP header.",
    ".req_options" = "A named list of curl options passed to `httr2::req_options()`. Useful for timeouts, proxies, SSL, etc.",
    ".handle_response" = "A function taking an `httr2_response` and returning a value. If supplied, it overrides `.return_as` / `.json_parser` handling. See helpers like `oa3_content_or_stop()`.",
    ".json_auto_unbox" = "Logical. If TRUE, JSON bodies are encoded with `auto_unbox = TRUE` (jsonlite). Defaults to FALSE unless overridden."
  )
}

# Helper to format the docs for use in roxygen2 comments.
.format_docs_for_roxygen <- function() {
  docs <- .get_control_arg_docs()
  items <- sapply(names(docs), function(name) {
    paste0("\\item{`", name, "`}{", docs[[name]], "}")
  })
  paste("\\describe{", paste(items, collapse = ""), "}")
}
