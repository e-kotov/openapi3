# Defines a default value for NULL objects. A classic helper.
`%||%` <- function(x, y) {
  if (is.null(x)) y else x
}

# A simple helper to sanitize names for use as valid R function arguments.
# This prevents errors if an API parameter is named 'for' or 'if', for example.
.sanitize_name <- function(name) {
  make.names(name, unique = FALSE)
}
