# This file provides a single source of truth for the documentation of the
# special control arguments used in all generated operation functions.
.get_control_arg_docs <- function() {
  list(
    ".body" = "A list or object to be sent as the request body. If NULL (the default), the body will be constructed from any other top-level arguments you provide.",
    ".return_as" = "A string specifying the return format. Defaults to 'list'. Options are 'list' for a parsed R list, 'raw' for the raw httr2_response object, or 'string' for the raw JSON string.",
    ".json_parser" = "A string specifying which parser to use when .return_as = 'list'. Defaults to 'RcppSimdJson' (faster) or 'jsonlite'. Beware that their output may differ slightly.",
    ".headers" = "A named list of extra HTTP headers to add to the request.",
    ".auth" = "An authentication token or method (e.g., a bearer token string).",
    ".throttle_rate" = "A number to pass to `httr2::req_throttle()` to limit the rate of requests. For example, `15/60` means 15 requests per minute. This overrides any default rate set at client generation time.",
    ".build_only" = "A logical. If TRUE, the function will build and return the httr2_request object without performing it. Defaults to FALSE.",
    ".server" = "A string to override the base URL for this specific request. If provided, it will be used instead of the default server URL.",
    ".referer" = "A string to set the Referer HTTP header."
  )
}

# Helper function to format the docs for use in roxygen2 comments.
.format_docs_for_roxygen <- function() {
  docs <- .get_control_arg_docs()
  # Create a string like "\\describe{\\item{label}{desc}\\item{...}}"
  items <- sapply(names(docs), function(name) {
    paste0("\\item{`", name, "`}{", docs[[name]], "}")
  })
  paste("\\describe{", paste(items, collapse = ""), "}")
}
