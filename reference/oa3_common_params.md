# Common OA3 client parameters

Parameters reused across OA3 client builders and generators.

## Arguments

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
