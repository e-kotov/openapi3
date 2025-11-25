# Generate helper functions for API schemas

Reads the `components/schemas` section of the OpenAPI specification and
creates a helper R function for each defined schema. These functions
make it easy to construct the R list objects required for request
bodies.

## Usage

``` r
oa3_build_schemas(api)
```

## Arguments

- api:

  An `oa3_api` object from
  [`oa3_read_api()`](http://www.ekotov.pro/openapi3/reference/oa3_read_api.md).

## Value

A named list of functions with class `oa3_schemas`. Each function
corresponds to a schema and has named arguments for the schema's
properties.
