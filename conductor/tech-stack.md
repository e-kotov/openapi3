# Tech Stack

## Core Technologies
- **Primary Language:** [R](https://www.r-project.org/)
- **Architecture:** R Package structure designed for dynamic API interaction and code generation from OpenAPI 3.0/3.1 specifications.

## Networking & HTTP
- **[httr2](https://httr2.r-lib.org/):** Used as the primary, modern HTTP client for managing requests, responses, and authentication.
- **[curl](https://cran.r-project.org/package=curl):** Low-level network interface for robust connectivity.

## Data Processing & Serialization
- **[RcppSimdJson](https://eddelbuettel.github.io/RcppSimdJson/):** High-performance JSON parsing using SIMD instructions.
- **[jsonlite](https://jeroen.r-project.org/jsonlite/):** Standard R interface for JSON data.
- **[yaml](https://cran.r-project.org/package=yaml):** Parsing and writing YAML, essential for many OpenAPI specifications.

## Utilities & Tooling
- **[glue](https://glue.tidyverse.org/):** For clean, idiomatic string interpolation and template generation.
- **[cli](https://cli.r-lib.org/):** For building semantic, well-formatted, and high-quality user interfaces and error messages.
- **[stats](https://www.rdocumentation.org/packages/stats):** Core R statistical functions.

## Development & Documentation
- **[testthat](https://testthat.r-lib.org/):** Framework for unit testing (3rd Edition).
- **[httptest2](https://enpiar.com/r/httptest2/):** Mocking and testing HTTP requests.
- **[roxygen2](https://roxygen2.r-lib.org/):** In-line documentation generation.
- **[pkgdown](https://pkgdown.r-lib.org/):** Automated generation of the package website.
