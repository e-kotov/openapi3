# Load and normalize an OpenAPI v3 specification

Fetches and parses an OpenAPI v3 specification from a URL or local file
path, creating a client-ready API object.

## Usage

``` r
oa3_read_api(spec_path)
```

## Arguments

- spec_path:

  A URL or local file path to an OpenAPI v3 specification in either JSON
  or YAML format.

## Value

An `oa3_api` object, which is a list containing the parsed and
normalized specification, ready to be used by
[`oa3_build_operations()`](http://www.ekotov.pro/openapi3/reference/oa3_build_operations.md).

## Examples

``` r
if (FALSE) { # \dontrun{
  petstore_api <- oa3_read_api("https://petstore3.swagger.io/api/v3/openapi.json")
} # }
```
