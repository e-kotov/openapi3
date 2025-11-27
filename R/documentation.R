# This file provides a single source of truth for the documentation of the
# special control arguments used in all generated operation functions. #' Internal: docs for control arguments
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
    ".endpoint" = "A string to override the path for this specific request. If provided, it will be used instead of the default path from the specification. For example, use '/v2/users' to override the endpoint path.",
    ".referer" = "A string to set the Referer HTTP header.",
    ".req_options" = "A named list of curl options passed to `httr2::req_options()`. Useful for timeouts, proxies, SSL, etc.",
    ".handle_response" = "A function taking an `httr2_response` and returning a value. If supplied, it overrides `.return_as` / `.json_parser` handling. See helpers like `oa3_content_or_stop()`.",
    ".json_auto_unbox" = "Logical. If TRUE, JSON bodies are encoded with `auto_unbox = TRUE` (jsonlite). Defaults to FALSE unless overridden.",
    ".paginate" = "A logical, character string, or function to enable pagination. If TRUE (or \"link_header\"), uses Link headers. Other options: \"page_param\", \"cursor_param\", or a custom function. See `oa3_paginate()`."
  )
} # Helper to format the docs for use in roxygen2 comments.
.format_docs_for_roxygen <- function() {
  docs <- .get_control_arg_docs()
  items <- sapply(names(docs), function(name) {
    paste0("\\item{\\code{", name, "}}{", docs[[name]], "}")
  })
  paste("\\describe{", paste(items, collapse = "\n"), "}")
} #' Common OA3 client parameters
#'
#' Parameters reused across OA3 client builders and generators.
#'
#' @name oa3_common_params
#' @keywords internal
#'
#' @param default_return_as The default return type for all operations.
#' @param default_json_parser The default JSON parser for all operations.
#' @param default_headers Default HTTP headers for all operations (defaults to `list(Accept="*/*")`).
#' @param default_auth Default authentication method for all operations.
#' @param default_throttle_rate The default rate limit for all operations.
#' @param default_build_only The default build-only behavior for all operations.
#' @param default_server The default server URL for all operations.
#' @param default_referer The default Referer header for all operations.
#' @param default_req_options Default curl options (list) passed to `httr2::req_options()`.
#' @param default_json_auto_unbox Default value for `.json_auto_unbox` (logical, default TRUE).
#' @param default_handle_response Default response handler function (or NULL).
#' @param path_prefix Optional character vector; only operations under paths that start with any of these prefixes are built.
NULL
