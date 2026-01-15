#' Load and normalize an OpenAPI v3 specification
#'
#' Fetches and parses an OpenAPI v3 specification from a URL or local file path,
#' creating a client-ready API object.
#'
#' @param spec_path A URL or local file path to an OpenAPI v3 specification in
#'   either JSON or YAML format.
#'
#' @return An `oa3_api` object, which is a list containing the parsed and
#'   normalized specification, ready to be used by `oa3_build_operations()`.
#' @export
#' @examples
#' \dontrun{
#'   petstore_api <- oa3_read_api("https://petstore3.swagger.io/api/v3/openapi.json")
#' }
oa3_read_api <- function(spec_path) {
  spec_text <- .fetch_spec(spec_path)
  api <- .parse_spec(spec_text, spec_path)

  # Basic structural validation
  .oa3_validate_spec(api)

  api$.internal <- list(
    origin = spec_path,
    servers = .normalize_servers(api$servers, spec_path)
  )
  # Default to the first server
  api$.internal$selected_server <- api$.internal$servers[[1]]
  
  # Resolve internal references
  api <- .resolve_refs(api, api)

  class(api) <- "oa3_api"
  api
}

#' List the available servers from the specification
#'
#' Displays a data frame of the servers defined in the OpenAPI specification,
#' including their URL and description.
#'
#' @param api An `oa3_api` object from `oa3_read_api()`.
#' @return A `data.frame` with the server URLs and their descriptions.
#' @export
oa3_list_servers <- function(api) {
  if (!inherits(api, "oa3_api")) {
    cli::cli_abort("Input must be an {.cls oa3_api} object.")
  }
  servers <- api$.internal$servers
  urls <- vapply(servers, function(s) s$url, character(1))
  descriptions <- vapply(
    servers,
    function(s) s$description %||% "N/A",
    character(1)
  )

  data.frame(
    id = seq_along(urls),
    url = urls,
    description = descriptions
  )
}

#' Set the API server to use for requests
#'
#' Modifies the API object to use a different server. You can either select one
#' from the specification or provide a custom override URL.
#'
#' @param api An `oa3_api` object from `oa3_read_api()`.
#' @param server The server to select from the specification's list. Can be an
#'   integer index (e.g., `1`) or the full server URL string.
#' @param override_url A string specifying a custom base URL to use, ignoring the
#'   servers listed in the specification. Useful for redirecting requests to a
#'   staging or mock environment.
#'
#' @return The modified `oa3_api` object with the new server selected.
#' @export
oa3_set_server <- function(api, server = NULL, override_url = NULL) {
  if (!inherits(api, "oa3_api")) {
    cli::cli_abort("Input must be an {.cls oa3_api} object.")
  }
  if (!is.null(server) && !is.null(override_url)) {
    cli::cli_abort(
      "Please provide {.arg server} or {.arg override_url}, but not both."
    )
  }

  if (!is.null(override_url)) {
    if (
      !is.character(override_url) ||
        length(override_url) != 1 ||
        !grepl("^https?://", override_url)
    ) {
      cli::cli_abort(
        "{.arg override_url} must be a single, valid HTTP/HTTPS URL string."
      )
    }
    # Create a server object on the fly for the override
    api$.internal$selected_server <- list(
      url = override_url,
      description = "Custom override"
    )
    return(api)
  }

  if (!is.null(server)) {
    # Find the server in the existing list
    if (is.numeric(server) && server <= length(api$.internal$servers)) {
      api$.internal$selected_server <- api$.internal$servers[[server]]
      return(api)
    }
    if (is.character(server)) {
      for (s in api$.internal$servers) {
        if (s$url == server) {
          api$.internal$selected_server <- s
          return(api)
        }
      }
    }
    cli::cli_abort(
      c(
        "Server {.val {server}} not found.",
        "i" = "See {.fn oa3_list_servers} for options."
      )
    )
  }

  # Return the original object if no arguments are provided
  api
}


# --- Internal Helpers ---

.fetch_spec <- function(path) {
  is_http <- grepl("^https?://", path, ignore.case = TRUE)
  if (is_http) {
    req <- httr2::request(path)
    # We don't use req_error because we want to handle it ourselves with cli
    resp <- tryCatch(
      httr2::req_perform(req),
      error = function(e) {
        cli::cli_abort(
          c(
            "Failed to fetch specification from URL: {.url {path}}",
            "x" = "{e$message}"
          ),
          parent = e
        )
      }
    )

    if (httr2::resp_status(resp) >= 400) {
      cli::cli_abort(
        c(
          "Failed to fetch specification from URL: {.url {path}}",
          "x" = "HTTP {httr2::resp_status(resp)}: {httr2::resp_status_desc(resp)}"
        )
      )
    }

    httr2::resp_body_string(resp)
  } else if (file.exists(path)) {
    readChar(path, file.info(path)$size, useBytes = TRUE)
  } else {
    cli::cli_abort("Cannot find file: {.path {path}}")
  }
}

.parse_spec <- function(spec_text, path) {
  # Heuristic: if starts with {, try JSON first, otherwise YAML
  trimmed_text <- trimws(spec_text)
  is_likely_json <- startsWith(trimmed_text, "{")

  if (is_likely_json) {
    tryCatch(
      jsonlite::fromJSON(spec_text, simplifyVector = FALSE),
      error = function(e_json) {
        # Fallback to YAML if JSON fails (rare but possible for loose JSON)
        # But usually if it looks like JSON and fails, it's invalid JSON.
        # We'll try YAML anyway as a last resort.
        tryCatch(
          .parse_yaml(spec_text),
          error = function(e_yaml) {
            cli::cli_abort(
              c(
                "Failed to parse specification.",
                "x" = "Could not parse as JSON or YAML.",
                "i" = "JSON error: {e_json$message}",
                "i" = "YAML error: {e_yaml$message}"
              )
            )
          }
        )
      }
    )
  } else {
    # Assume YAML
    tryCatch(
      .parse_yaml(spec_text),
      error = function(e_yaml) {
        # Fallback to JSON just in case heuristic was wrong (e.g. leading comments?)
        tryCatch(
          jsonlite::fromJSON(spec_text, simplifyVector = FALSE),
          error = function(e_json) {
             cli::cli_abort(
              c(
                "Failed to parse specification.",
                "x" = "Could not parse as YAML or JSON.",
                "i" = "YAML error: {e_yaml$message}",
                "i" = "JSON error: {e_json$message}"
              )
            )
          }
        )
      }
    )
  }
}

.parse_yaml <- function(text) {
  # Pre-process YAML to prevent "." from being converted to NA
  # The yaml package tries to convert standalone "." to numeric, which fails
  spec_lines <- strsplit(text, "\n")[[1]]
  spec_lines <- gsub(": \\.$", ": \".\"", spec_lines)
  spec_lines <- gsub("^([ ]+)- \\.$", "\\1- \".\"", spec_lines)
  spec_text_clean <- paste(spec_lines, collapse = "\n")
  yaml::yaml.load(spec_text_clean)
}

.normalize_servers <- function(servers, spec_path) {
  if (is.null(servers)) {
    base_url <- dirname(spec_path)
    return(list(list(
      url = base_url,
      description = "Default server from spec location"
    )))
  }
  lapply(servers, function(s) {
    # If it's an absolute URL (with any scheme) or a template (starts with {), leave it alone
    if (grepl("^[a-zA-Z][a-zA-Z0-9+.-]*://", s$url) || startsWith(s$url, "{")) {
      return(s)
    }

    # Otherwise treat as relative path
    parsed_spec_url <- httr2::url_parse(spec_path)
    # set the path on the parsed URL object, then build
    parsed_spec_url$path <- s$url
    s$url <- httr2::url_build(parsed_spec_url)
    s
  })
}

.oa3_validate_spec <- function(api) {
  if (!"openapi" %in% names(api) || !startsWith(api[["openapi"]], "3.")) {
    cli::cli_warn(
      "Specification does not appear to be an OpenAPI v3 document."
    )
  }
  
  if (is.null(api[["info"]])) {
    cli::cli_warn("Specification is missing the required {.field info} field.")
  }
  
  if (is.null(api[["paths"]])) {
    cli::cli_abort("Specification has no {.field paths} defined.")
  }
  
  invisible(api)
}
