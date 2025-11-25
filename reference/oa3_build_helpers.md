# Build helper functions for complex GET parameters

Scans the OpenAPI specification for GET parameters that have complex,
structured formats defined in their description field. It then
auto-generates R helper functions to make constructing these parameter
strings simple and error-free.

## Usage

``` r
oa3_build_helpers(api)
```

## Arguments

- api:

  An `oa3_api` object from
  [`oa3_read_api()`](http://www.ekotov.pro/openapi3/reference/oa3_read_api.md).

## Value

A named list of helper functions with class `oa3_helpers`.
