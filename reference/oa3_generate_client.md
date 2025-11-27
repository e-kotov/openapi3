# Generate R Client Functions from OpenAPI 3 Specification

Creates R client functions from an OpenAPI 3.x specification. Each API
endpoint becomes a separate R function with appropriate documentation,
type checking, and parameter handling.

## Usage

``` r
oa3_generate_client(
  spec_path,
  out_file,
  source_note = "auto",
  split_files = FALSE,
  fun_prefix = NULL,
  default_return_as = "list",
  default_json_parser = "RcppSimdJson",
  default_headers = list(Accept = "*/*"),
  default_auth = NULL,
  default_throttle_rate = NULL,
  default_build_only = FALSE,
  default_server = NULL,
  default_referer = NULL,
  default_req_options = NULL,
  default_json_auto_unbox = TRUE,
  default_handle_response = NULL,
  path_prefix = NULL
)
```

## Arguments

- spec_path:

  Path to the OpenAPI specification file (local path or URL).

- out_file:

  Output file path. If `split_files=TRUE`, this becomes the output
  directory

- source_note:

  Source note to include in generated code. Set to "auto" to derive from
  spec, or NULL to omit

- split_files:

  If TRUE, generate one file per operation instead of a single file

- fun_prefix:

  An optional character string to prepend to all generated function
  names.

- default_return_as:

  The default return type for all operations.

- default_json_parser:

  The default JSON parser for all operations.

- default_headers:

  Default HTTP headers for all operations (defaults to
  `list(Accept="*/*")`).

- default_auth:

  Default authentication method for all operations.

- default_throttle_rate:

  The default rate limit for all operations.

- default_build_only:

  The default build-only behavior for all operations.

- default_server:

  The default server URL for all operations.

- default_referer:

  The default Referer header for all operations.

- default_req_options:

  Default curl options (list) passed to
  [`httr2::req_options()`](https://httr2.r-lib.org/reference/req_options.html).

- default_json_auto_unbox:

  Default value for `.json_auto_unbox` (logical, default TRUE).

- default_handle_response:

  Default response handler function (or NULL).

- path_prefix:

  Optional character vector; only operations under paths that start with
  any of these prefixes are built.

## Value

Writes client code to the specified output location and returns
invisible(NULL)

## Details

The function generates R client code with the following features:

- Full roxygen documentation including descriptions and parameter
  details

- Proper handling of path, query and body parameters

- Support for authentication, custom headers, and other HTTP options

- Flexible response handling with multiple return formats

- Built-in parameter validation

Control arguments in generated functions include:

- Authentication via `.auth`

- Custom headers via `.headers`

- Response format via `.return_as`

- Request throttling via `.throttle_rate`

- And more

## Examples

``` r
if (FALSE) { # \dontrun{
# Generate from local spec file
oa3_generate_client("path/to/openapi.json", "api_client.R")

# Generate from URL with custom defaults and a function prefix
oa3_generate_client(
  "https://api.example.com/openapi.json",
  "api_client.R",
  fun_prefix = "my_api",
  default_headers = list(Accept = "application/json"),
  default_throttle_rate = 10
)
} # }
```
