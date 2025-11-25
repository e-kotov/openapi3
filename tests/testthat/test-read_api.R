test_that("oa3_read_api can read a YAML spec", {
  # Find the example spec file in the package
  spec_path <- system.file(
    "extdata", "openapi3_examples", "3_0", "petstore-expanded.yaml",
    package = "openapi3",
    mustWork = TRUE
  )

  # Read the API spec
  api <- oa3_read_api(spec_path)

  # Check the class
  expect_s3_class(api, "oa3_api")

  # Check for top-level components
  expect_true("openapi" %in% names(api))
  expect_true("info" %in% names(api))
  expect_true("paths" %in% names(api))
  expect_true("components" %in% names(api))

  # Check the version
  expect_equal(api$openapi, "3.0.0")

  # Check internal metadata
  expect_true(".internal" %in% names(api))
  expect_equal(api$.internal$origin, spec_path)
  expect_true(is.list(api$.internal$servers))
  expect_true(is.list(api$.internal$selected_server))
})
