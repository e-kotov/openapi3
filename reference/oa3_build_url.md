# Build a URL for an operation without performing it

Build a URL for an operation without performing it

## Usage

``` r
oa3_build_url(op, ...)
```

## Arguments

- op:

  Either an `oa3_operation` function or an `httr2_request`.

- ...:

  If `op` is a function, arguments to build the request; you can pass
  `.server`, query args, etc.

## Value

A character URL.
