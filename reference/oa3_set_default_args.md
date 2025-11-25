# Change (add) default arguments of a generated function

Change (add) default arguments of a generated function

## Usage

``` r
oa3_set_default_args(fun, ...)
```

## Arguments

- fun:

  A function (e.g., an operation function).

- ...:

  Named defaults to inject into `formals(fun)`.

## Value

A modified function with updated defaults.
