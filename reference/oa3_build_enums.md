# Build a tab-completion-friendly registry of enum values

Build a tab-completion-friendly registry of enum values

## Usage

``` r
oa3_build_enums(api)
```

## Arguments

- api:

  An `oa3_api` from
  [`oa3_read_api()`](http://www.ekotov.pro/openapi3/reference/oa3_read_api.md).

## Value

An object of class `oa3_enums` where each item is an environment whose
names are enum constants and whose values are those same strings. Use
`$` to discover choices, e.g., oa3_enums\$RentalFormFactor\$BICYCLE
