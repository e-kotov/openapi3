# List the available servers from the specification

Displays a data frame of the servers defined in the OpenAPI
specification, including their URL and description.

## Usage

``` r
oa3_list_servers(api)
```

## Arguments

- api:

  An `oa3_api` object from
  [`oa3_read_api()`](http://www.ekotov.pro/openapi3/reference/oa3_read_api.md).

## Value

A `data.frame` with the server URLs and their descriptions.
