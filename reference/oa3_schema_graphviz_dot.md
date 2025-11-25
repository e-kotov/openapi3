# Produce a simple Graphviz DOT graph of schema references

Draws edges from a schema to other schemas it references via properties'
`$ref` or via `allOf`. Useful for quick visual inspection.

## Usage

``` r
oa3_schema_graphviz_dot(api, focus = NULL)
```

## Arguments

- api:

  An `oa3_api` from
  [`oa3_read_api()`](http://www.ekotov.pro/openapi3/reference/oa3_read_api.md).

- focus:

  Optional character vector of schema names to include (and their
  neighbors).

## Value

A character string containing Graphviz DOT.
