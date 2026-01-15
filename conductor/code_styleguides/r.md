# R Code Style Guide

Adheres to strict tidyverse conventions, optimized for modern R (4.1+) and package development.

## 1. Syntax & Formatting

- **Assignment:** Always use `<-`, never `=`.
- **Pipe:** Use the native pipe `|>` (requires R 4.1+), not `%>%` (magrittr).
- **Line Length:** Maximum 80 characters.
- **Indentation:** 2 spaces (no tabs).
- **Boolean:** Use `TRUE` and `FALSE`, never `T` or `F`.
- **Spacing:**
    - Space after commas: `c(a, b, c)`
    - Space around infix operators: `x + y`, `x == y`
    - No space before opening parentheses: `mean(x)`
    - Space before opening curly braces: `function() {`

## 2. Naming Conventions

- **Functions & Variables:** `snake_case` (e.g., `generate_client`, `api_key`).
- **Private/Internal Functions:** Prefix with `.` (e.g., `.validate_input`).
- **Files:** `snake_case` matching the primary function name (e.g., `R/generate_client.R`).
- **Classes (S3):** `snake_case` (e.g., `api_client`).
- **Classes (R6):** `UpperCamelCase` (e.g., `ApiClient`).

## 3. Package Development

- **Imports:**
    - Always use `package::function()` for occasional calls or to avoid conflicts.
    - Never use `library()` or `require()` inside package code.
- **Documentation:**
    - Use `roxygen2` for all documentation.
    - Every exported function must have `@param`, `@return`, and `@examples`.
    - Use `@noRd` for internal functions and `@keywords internal`.
- **Testing:**
    - Use `testthat` (Edition 3).
    - Tests typically live in `tests/testthat/test-<filename>.R`.
    - Use snapshot testing (`expect_snapshot`) for complex outputs.

## 4. Modern R Idioms

- **Lambda Functions:** Use `\(x) x + 1` instead of `function(x) x + 1` where concise.
- **String Interpolation:** Use `glue::glue()` for constructing strings.
- **Error Handling:** Use `cli::cli_abort()` for clear, formatted error messages.

## 5. Tidyverse Compatibility

- **Data Masking:**
    - Use `{{ var }}` to embrace user arguments in `dplyr` verbs.
    - Use `.data[[var]]` when working with character strings.
    - Document data-masked arguments with `<data-masked>`.

## 6. Example

```r
#' Calculate Mean by Group
#'
#' @param data A data frame.
#' @param group_var <data-masked> The grouping variable.
#' @param value_var <data-masked> The numeric variable to summarize.
#'
#' @return A data frame with grouped means.
#' @export
#' @importFrom dplyr group_by summarize
#' @importFrom rlang {{
calculate_mean <- function(data, group_var, value_var) {
  data |>
    dplyr::group_by({{ group_var }}) |>
    dplyr::summarize(
      mean_val = mean({{ value_var }}, na.rm = TRUE)
    )
}
```
