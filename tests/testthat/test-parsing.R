test_that("oa3_read_api detects format from extension", {
  # JSON file
  json_file <- tempfile(fileext = ".json")
  writeLines('{"openapi": "3.0.0", "info": {"title": "T", "version": "1"}, "paths": {}}', json_file)
  expect_s3_class(oa3_read_api(json_file), "oa3_api")

  # YAML file
  yaml_file <- tempfile(fileext = ".yaml")
  writeLines("openapi: 3.0.0\ninfo:\n  title: T\n  version: '1'\npaths: {}", yaml_file)
  expect_s3_class(oa3_read_api(yaml_file), "oa3_api")
})

test_that("oa3_read_api handles mismatch between extension and content", {
  # YAML content in .json file -> Should fail JSON parse, maybe try YAML?
  # Current impl: if .json, strictly jsonlite::fromJSON.
  # We want to be robust, so maybe fallback?
  # The spec says: "Automatically detect if the source is JSON or YAML."
  # So if extension check fails, we should try the other.

  bad_json <- tempfile(fileext = ".json")
  writeLines("openapi: 3.0.0\ninfo:\n  title: T\n  version: '1'\npaths: {}", bad_json)

  # Should pass if we implement robust fallback
  expect_s3_class(oa3_read_api(bad_json), "oa3_api")
})

test_that("oa3_read_api handles unknown extension", {
  no_ext <- tempfile()
  writeLines('{"openapi": "3.0.0", "info": {"title": "T", "version": "1"}, "paths": {}}', no_ext)
  expect_s3_class(oa3_read_api(no_ext), "oa3_api")
})

test_that("oa3_read_api parses JSON as JSON not YAML", {
  # JSON is valid YAML, but jsonlite handles types better (e.g. TRUE/FALSE vs "true"/"false")
  # We prefer jsonlite for JSON.
  json_file <- tempfile(fileext = ".json")
  writeLines('{"openapi": "3.0.0", "info": {"title": "T", "version": "1"}, "paths": {}, "x-val": true}', json_file)

  api <- oa3_read_api(json_file)
  expect_true(api$`x-val`)
  expect_type(api$`x-val`, "logical")
})
