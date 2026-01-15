test_that("oa3_read_api throws informative error for missing file", {
  expect_error(
    oa3_read_api("non_existent_file.yaml"),
    class = "rlang_error"
  )
})

test_that("oa3_read_api warns for missing openapi version and errors for missing paths", {

  # Create a dummy file that is valid YAML but not a valid OpenAPI spec

  tmp_file <- tempfile(fileext = ".yaml")

  writeLines("

info:

  title: Test

  version: 1.0.0

not_openapi: true", tmp_file)

  on.exit(unlink(tmp_file))



  # Should warn about missing openapi version AND error about missing paths

  expect_warning(

    expect_error(

      oa3_read_api(tmp_file),

      "Specification has no paths defined",

      class = "rlang_error"

    ),

    "Specification does not appear to be an OpenAPI v3 document"

  )

})



test_that("oa3_read_api errors for missing paths even if openapi version is present", {

  tmp_file <- tempfile(fileext = ".yaml")

  writeLines("

openapi: 3.0.0

info:

  title: Test

  version: 1.0.0

", tmp_file)

  on.exit(unlink(tmp_file))



  # Should NOT warn, but should error

  expect_error(

    oa3_read_api(tmp_file),

    "Specification has no paths defined",

    class = "rlang_error"

  )

})
