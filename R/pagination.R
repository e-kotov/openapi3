#' Paginate a request
#'
#' @description
#' Helper to perform paginated requests using `httr2::req_perform_iterative()`.
#' It supports common pagination patterns like Link headers, page parameters, and cursors.
#'
#' @param req A `httr2` request object.
#' @param method The pagination method to use. One of:
#'   * `"link_header"`: Uses RFC 5988 Link headers (common in GitHub, GitLab).
#'   * `"page_param"`: Increments a query parameter (e.g., `page` or `offset`).
#'   * `"cursor_param"`: Extracts a cursor from the response and passes it to the next request.
#'   * A function: A custom function that takes `(resp, req)` and returns the next request or `NULL`.
#' @param ... Additional arguments passed to the specific pagination method.
#'   * For `"page_param"`: `param` (default "page"), `init` (default 1), `step` (default 1).
#'   * For `"cursor_param"`: `param` (default "cursor"), `resp_param` (default "next_cursor").
#' @param max_reqs Maximum number of requests to perform. Default is `Inf`.
#'
#' @return A list of responses (if `req_perform_iterative` is used).
#' @export
oa3_paginate <- function(req, method = "link_header", max_reqs = Inf, ...) {
  if (!requireNamespace("httr2", quietly = TRUE)) {
    stop("The 'httr2' package is required for pagination.", call. = FALSE)
  }

  next_req_fn <- NULL

  if (is.function(method)) {
    next_req_fn <- method
  } else if (is.character(method) && length(method) == 1) {
    if (method == "link_header") {
      next_req_fn <- .oa3_page_link_header
    } else if (method == "page_param") {
      next_req_fn <- .oa3_page_param(...)
    } else if (method == "cursor_param") {
      next_req_fn <- .oa3_page_cursor(...)
    } else {
      stop("Unknown pagination method: ", method, call. = FALSE)
    }
  } else {
    stop("`method` must be a string or a function.", call. = FALSE)
  }

  httr2::req_perform_iterative(req, next_req = next_req_fn, max_reqs = max_reqs)
}

# --- Internal Pagination Strategies ---

.oa3_page_link_header <- function(resp, req) {
  # httr2::req_url_query might have been used, so we need to respect that.
  # But Link header usually gives a full URL.

  link_url <- .get_link_next(resp)
  if (is.null(link_url)) {
    return(NULL)
  }

  # Update the existing request's URL based on the Link header.
  httr2::req_url(req, link_url)
}

.get_link_next <- function(resp) {
  link <- httr2::resp_header(resp, "Link")
  if (is.null(link)) {
    return(NULL)
  }

  # Parse Link header: <url>; rel="next"
  # Very basic regex parsing
  parts <- strsplit(link, ",")[[1]]
  for (p in parts) {
    if (grepl('rel="next"', p, ignore.case = TRUE)) {
      match <- regexpr("<([^>]+)>", p)
      if (match[1] != -1) {
        return(substr(
          p,
          match[1] + 1,
          match[1] + attr(match, "match.length") - 2
        ))
      }
    }
  }
  NULL
}

.oa3_page_param <- function(param = "page", init = 1, step = 1) {
  # We need to maintain state (current page).
  # req_perform_iterative doesn't pass a state object, but we can inspect the previous request URL.

  function(resp, req) {
    # Stop if 404 or empty body (heuristic)
    if (httr2::resp_status(resp) == 404) {
      return(NULL)
    }

    # Try to parse current value from req
    # This is tricky because req$url might not have it if it was set via req_url_query
    # We can try to parse the URL

    # Simpler approach: Inspect the *response* to see if we are done?
    # Or just blindly increment.

    # Let's try to find the current param value in the request URL
    url <- req$url
    parsed <- httr2::url_parse(url)
    query <- parsed$query

    current_val <- if (!is.null(query[[param]])) {
      as.numeric(query[[param]])
    } else {
      init
    }

    # If we can't parse it, assume init
    if (is.na(current_val)) {
      current_val <- init
    }

    next_val <- current_val + step

    # Heuristic: If response body is empty list/array, stop?
    # This depends heavily on the API.
    # For now, let's assume the user handles termination via max_reqs or the API returns 404/Link header.
    # BUT, page_param usually implies we keep going until... when?
    # httr2::iterate_with_offset checks for empty body.

    # Let's use a simple heuristic: if body is empty JSON list `[]`, stop.
    is_json <- grepl(
      "application/json",
      httr2::resp_content_type(resp),
      fixed = TRUE
    )
    if (is_json) {
      body <- tryCatch(httr2::resp_body_json(resp), error = function(e) NULL)
      if (is.list(body) && length(body) == 0) return(NULL)
    }

    httr2::req_url_query(req, !!param := next_val)
  }
}

.oa3_page_cursor <- function(param = "cursor", resp_param = "next_cursor") {
  function(resp, req) {
    # Extract cursor from response
    body <- tryCatch(httr2::resp_body_json(resp), error = function(e) NULL)
    if (is.null(body)) {
      return(NULL)
    }

    # Support nested keys via "meta.cursor"
    keys <- strsplit(resp_param, "\\.")[[1]]
    val <- body
    for (k in keys) {
      if (is.list(val) && k %in% names(val)) {
        val <- val[[k]]
      } else {
        val <- NULL
        break
      }
    }

    if (is.null(val) || val == "") {
      return(NULL)
    }

    httr2::req_url_query(req, !!param := val)
  }
}
