#' Load and normalize an OpenAPI v3 specification
#'
#' Fetches and parses an OpenAPI v3 specification from a URL or local file path,
#' creating a client-ready API object.
#'
#' @param spec_path A URL or local file path to an OpenAPI v3 specification in
#'   either JSON or YAML format.
#'
#' @return An `oa3_api` object, which is a list containing the parsed and
#'   normalized specification, ready to be used by `oa3_get_operations()`.
#' @export
#' @examples
#' \dontrun{
#'   petstore_api <- oa3_load_spec("https://petstore3.swagger.io/api/v3/openapi.json")
#' }
oa3_load_spec <- function(spec_path) {
  spec_text <- .fetch_spec(spec_path)
  api <- .parse_spec(spec_text, spec_path)

  if (!"openapi" %in% names(api) || !startsWith(api$openapi, "3.")) {
    warning(
      "Specification does not appear to be an OpenAPI v3 document.",
      call. = FALSE
    )
  }
  if (is.null(api$paths)) {
    stop("Specification has no 'paths' defined.", call. = FALSE)
  }

  api$.internal <- list(
    origin = spec_path,
    servers = .normalize_servers(api$servers, spec_path)
  )
  # Default to the first server
  api$.internal$selected_server <- api$.internal$servers[[1]]

  class(api) <- "oa3_api"
  api
}

#' List the available servers from the specification
#'
#' Displays a data frame of the servers defined in the OpenAPI specification,
#' including their URL and description.
#'
#' @param api An `oa3_api` object from `oa3_load_spec()`.
#' @return A `data.frame` with the server URLs and their descriptions.
#' @export
oa3_list_servers <- function(api) {
  if (!inherits(api, "oa3_api")) {
    stop("Input must be an 'oa3_api' object.", call. = FALSE)
  }
  servers <- api$.internal$servers
  # Extract URL and description, providing a default for missing descriptions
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

#' Set the API server to use for requests by selection
#'
#' Modifies the API object to use a different server from the list provided
#' in the OpenAPI specification.
#'
#' @param api An `oa3_api` object from `oa3_load_spec()`.
#' @param server The server to use. Can be an integer index (e.g., `1` for the first server)
#'   or the full server URL string from the list of available servers.
#'
#' @return The modified `oa3_api` object with the new server selected.
#' @export
oa3_set_server <- function(api, server = 1) {
  if (!inherits(api, "oa3_api")) {
    stop("Input must be an 'oa3_api' object.", call. = FALSE)
  }
  # Find the server in the existing list
  for (s in api$.internal$servers) {
    if (is.numeric(server) && server <= length(api$.internal$servers)) {
      api$.internal$selected_server <- api$.internal$servers[[server]]
      return(api)
    }
    if (is.character(server) && s$url == server) {
      api$.internal$selected_server <- s
      return(api)
    }
  }
  stop(
    "Server not found. Please use a valid index or URL from `oa3_list_servers()`.",
    call. = FALSE
  )
}

#' Set a custom endpoint URL, overriding the specification
#'
#' Modifies the API object to use a specific base URL for all requests,
#' ignoring the servers listed in the OpenAPI specification. This is useful for
#' redirecting requests to a different environment (e.g., a local mock server
#' or a staging environment).
#'
#' @param api An `oa3_api` object from `oa3_load_spec()`.
#' @param url A string specifying the exact base URL to use for requests,
#'   e.g., `"http://localhost:8080"`.
#'
#' @return The modified `oa3_api` object.
#' @export
oa3_set_endpoint <- function(api, url) {
  if (!inherits(api, "oa3_api")) {
    stop("Input must be an 'oa3_api' object.", call. = FALSE)
  }
  if (!is.character(url) || length(url) != 1 || !grepl("^https?://", url)) {
    stop("`url` must be a single, valid HTTP/HTTPS URL string.", call. = FALSE)
  }
  # Create a server object on the fly for the override
  api$.internal$selected_server <- list(
    url = url,
    description = "Custom override"
  )
  api
}


# --- Internal Helpers ---

.fetch_spec <- function(path) {
  is_http <- grepl("^https?://", path, ignore.case = TRUE)
  if (is_http) {
    resp <- httr2::request(path) |> httr2::req_perform()
    httr2::resp_body_string(resp)
  } else if (file.exists(path)) {
    readChar(path, file.info(path)$size, useBytes = TRUE)
  } else {
    stop("Cannot find file: ", path, call. = FALSE)
  }
}

.parse_spec <- function(spec_text, path) {
  if (grepl("\\.json$", path, ignore.case = TRUE)) {
    jsonlite::fromJSON(spec_text, simplifyVector = FALSE)
  } else if (grepl("\\.ya?ml$", path, ignore.case = TRUE)) {
    yaml::yaml.load(spec_text)
  } else {
    tryCatch(
      yaml::yaml.load(spec_text),
      error = function(e) jsonlite::fromJSON(spec_text, simplifyVector = FALSE)
    )
  }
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
    if (!grepl("^https?://", s$url)) {
      parsed_spec_url <- httr2::url_parse(spec_path)
      s$url <- httr2::url_build(parsed_spec_url, path = s$url)
    }
    s
  })
}
