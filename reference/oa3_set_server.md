# Set the API server to use for requests

Modifies the API object to use a different server. You can either select
one from the specification or provide a custom override URL.

## Usage

``` r
oa3_set_server(api, server = NULL, override_url = NULL)
```

## Arguments

- api:

  An `oa3_api` object from
  [`oa3_read_api()`](http://www.ekotov.pro/openapi3/reference/oa3_read_api.md).

- server:

  The server to select from the specification's list. Can be an integer
  index (e.g., `1`) or the full server URL string.

- override_url:

  A string specifying a custom base URL to use, ignoring the servers
  listed in the specification. Useful for redirecting requests to a
  staging or mock environment.

## Value

The modified `oa3_api` object with the new server selected.
