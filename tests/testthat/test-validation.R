test_that("oa3_validate_spec catches missing info", {
  spec <- list(
    openapi = "3.0.0",
    paths = list()
  )
  
  # This should warn or error depending on how strict we want to be.
  # The task says "structural validation". 
  # Info is REQUIRED in OpenAPI spec.
  expect_warning(
    .oa3_validate_spec(spec),
    "Specification is missing the required info field"
  )
})

test_that("oa3_validate_spec catches invalid version", {
  spec <- list(
    openapi = "2.0",
    info = list(title = "Test", version = "1.0.0"),
    paths = list()
  )
  
  expect_warning(
    .oa3_validate_spec(spec),
    "OpenAPI v3 document"
  )
})
