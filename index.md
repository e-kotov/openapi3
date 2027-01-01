# openapi3

The goal of `openapi3` is to allow dynamically convert OpenAPI 3
specifications into R functions and auto-generate low-level client R
packages. Why is it needed? Well, I just don’t like the way
<https://github.com/OpenAPITools/openapi-generator> does it, and how
<https://github.com/jonthegeek/beekeeper/> and
<https://github.com/jonthegeek/rapid> seem to be stale for 2 years now
with no real support for OpenAPI 3.0+. There is
<https://github.com/bergant/rapiclient> but it needs a significant
refactor to support OpenAPI 3.0+, the issue to do it is also rather
stale <https://github.com/bergant/rapiclient/issues/11> since 2019, and
frankly it would not do what I want it to do even if it was updated. So
here we are, with `openapi3` draft R package that I made for my own
needs, use at your own risk, it may break any time now.

## Installation

You can install the development version of `openapi3` from
[GitHub](https://github.com/e-kotov/openapi3) with:

``` r

# install.packages("pak")
pak::pak("e-kotov/openapi3")
```

## Example

This is a basic example which shows you how to solve a common problem:

``` r

library(openapi3)
## basic example code
```
