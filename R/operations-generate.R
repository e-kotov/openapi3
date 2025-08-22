#' Generate R functions for each API operation
#'
#' Parses an `oa3_api` object and creates a callable R function for each
#' operation defined in the specification.
#'
#' @param api An `oa3_api` object from `oa3_load_spec()`.
#' @return A named list of functions, where each name is the `operationId` from
#'   the specification.
#' @export
oa3_get_operations <- function(api) {
  if (!inherits(api, "oa3_api")) {
    stop("Input must be an 'oa3_api' object.", call. = FALSE)
  }
  operations <- .gather_operations(api)
  op_functions <- lapply(operations, .create_operation_function, api = api)
  names(op_functions) <- names(operations)
  class(op_functions) <- "oa3_operations"
  op_functions
}

# --- Internal Hybrid Function Generator ---

.create_operation_function <- function(op_def, api) {
  params <- op_def$parameters %||% list()
  arg_names <- vapply(params, function(p) .sanitize_name(p$name), character(1))
  fn_args <- stats::setNames(rep(list(NULL), length(arg_names)), arg_names)

  if (!is.null(op_def$requestBody)) {
    fn_args$.body <- NULL
  }

  fn_args <- c(
    fn_args,
    list(
      .parse_as = "list",
      .parser = "jsonlite",
      .headers = NULL,
      .auth = NULL,
      ... = quote(expr = )
    )
  )

  # --- NEW, MORE ROBUST APPROACH ---
  # We create a function that calls a helper, rather than using substitute().
  # This provides a much cleaner evaluation environment.
  fn_body <- body(function() {
    # Capture all arguments passed to this function
    all_args <- as.list(match.call())[-1]

    # Explicitly add the formal arguments to get their default values if not provided
    formal_args <- formals()
    for (arg_name in names(formal_args)) {
      if (!arg_name %in% names(all_args)) {
        all_args[[arg_name]] <- formal_args[[arg_name]]
      }
    }

    .execute_operation(op_def, api, all_args)
  })

  # Inject the op_def and api objects into the function's environment
  # so the body can find them.
  fn_env <- new.env(parent = globalenv())
  fn_env$op_def <- op_def
  fn_env$api <- api
  fn_env$.execute_operation <- .execute_operation # Make helper available

  fn <- function() {}
  formals(fn) <- fn_args
  body(fn) <- fn_body
  environment(fn) <- fn_env

  attr(fn, "definition") <- op_def
  return(fn)
}

# --- NEW HELPER: This function contains the actual logic ---
.execute_operation <- function(op_def, api, all_args) {
  req <- .build_request(op_def, api, all_args)
  resp <- httr2::req_perform(req)

  parse_as <- all_args$.parse_as %||% "list"
  parser <- all_args$.parser %||% "jsonlite"

  switch(
    parse_as,
    "raw" = return(resp),
    "string" = return(httr2::resp_body_string(resp)),
    "list" = {
      switch(
        parser,
        "jsonlite" = return(httr2::resp_body_json(resp)),
        "rcppsimdjson" = {
          if (!requireNamespace("RcppSimdJson", quietly = TRUE)) {
            stop("Package 'RcppSimdJson' is required.", call. = FALSE)
          }
          return(RcppSimdJson::fparse(httr2::resp_body_string(resp)))
        },
        stop("Unknown .parser: '", parser, "'.", call. = FALSE)
      )
    },
    stop("Unknown .parse_as: '", parse_as, "'.", call. = FALSE)
  )
}


# --- .build_request and .gather_operations remain the same ---
.build_request <- function(op_def, api, args) {
  server_url <- api$.internal$selected_server$url
  req <- httr2::request(server_url) |>
    httr2::req_method(op_def$method)

  params <- op_def$parameters %||% list()
  path_params <- list()

  for (p in params) {
    arg_val <- args[[.sanitize_name(p$name)]]
    if (is.null(arg_val)) {
      next
    }

    param_in <- p[["in"]]
    if (is.null(param_in) || !is.character(param_in) || length(param_in) != 1) {
      warning(
        "Skipping parameter '",
        p$name,
        "' due to invalid 'in' field.",
        call. = FALSE
      )
      next
    }

    switch(
      param_in,
      path = {
        path_params[[p$name]] <- arg_val
      },
      query = {
        req <- httr2::req_url_query(
          req,
          !!!stats::setNames(list(arg_val), p$name)
        )
      },
      header = {
        req <- httr2::req_headers(
          req,
          !!!stats::setNames(list(arg_val), p$name)
        )
      }
    )
  }

  path_template <- names(op_def$path)
  if (length(path_template) != 1 || !is.character(path_template)) {
    stop(
      "Internal error: Could not determine a valid path template for operation '",
      op_def$operationId,
      "'.",
      call. = FALSE
    )
  }

  path_expanded <- glue::glue_data(
    path_params,
    path_template,
    .transformer = httr2::req_url_path_fragment
  )
  req <- httr2::req_url_path_append(req, path_expanded)

  # Enhanced Body Handling
  if (!is.null(op_def$requestBody)) {
    body_content <- args$.body
    if (is.null(body_content)) {
      formal_param_names <- vapply(
        params,
        function(p) .sanitize_name(p$name),
        character(1)
      )
      control_arg_names <- c(
        ".body",
        ".parse_as",
        ".parser",
        ".headers",
        ".auth"
      )
      known_arg_names <- c(formal_param_names, control_arg_names)

      # The remaining arguments are assumed to be for the body.
      body_args_names <- setdiff(names(args), known_arg_names)
      body_args <- args[body_args_names]

      if (length(body_args) > 0) {
        body_content <- body_args
      }
    }

    if (!is.null(body_content)) {
      content_types <- names(op_def$requestBody$content)
      if (length(content_types) == 0) {
        stop(
          "Operation '",
          op_def$operationId,
          "' has a requestBody but no content type defined.",
          call. = FALSE
        )
      }
      content_type <- content_types[[1L]]

      req <- switch(
        content_type,
        "application/json" = httr2::req_body_json(req, body_content),
        "application/x-www-form-urlencoded" = httr2::req_body_form(
          req,
          !!!body_content
        ),
        "multipart/form-data" = httr2::req_body_multipart(req, !!!body_content),
        httr2::req_body_json(req, body_content)
      )
    }
  }

  if (!is.null(args$.auth)) {
    req <- httr2::req_auth_bearer_token(req, args$.auth)
  }
  if (!is.null(args$.headers)) {
    req <- httr2::req_headers(req, !!!args$.headers)
  }
  req
}

.gather_operations <- function(api) {
  ops_list <- list()
  for (path_name in names(api$paths)) {
    path_item <- api$paths[[path_name]]

    path_params_raw <- path_item$parameters %||% list()
    path_params <- Filter(
      function(p) !is.null(p$name) && !is.null(p$`in`),
      path_params_raw
    )

    for (method in c(
      "get",
      "put",
      "post",
      "delete",
      "patch",
      "options",
      "head",
      "trace"
    )) {
      op <- path_item[[method]]
      if (is.null(op) || is.null(op$operationId)) {
        next
      }

      op$method <- toupper(method)
      op$path <- stats::setNames(list(path_item), path_name)

      op_params_raw <- op$parameters %||% list()
      op_params <- Filter(
        function(p) !is.null(p$name) && !is.null(p$`in`),
        op_params_raw
      )

      combined_params_list <- c(path_params, op_params)
      param_names <- vapply(
        combined_params_list,
        function(p) paste(p$name, p$`in`),
        character(1)
      )

      unique_params <- combined_params_list[
        !duplicated(param_names, fromLast = TRUE)
      ]
      op$parameters <- unique_params

      ops_list[[op$operationId]] <- op
    }
  }
  ops_list
}
