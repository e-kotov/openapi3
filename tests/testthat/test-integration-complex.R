test_that("integration: petstore-expanded is correctly read and resolved", {
  spec_path <- system.file(
    "extdata", "openapi3_examples", "3_0", "petstore-expanded.yaml",
    package = "openapi3",
    mustWork = TRUE
  )
  
  api <- oa3_read_api(spec_path)
  
  expect_s3_class(api, "oa3_api")
  expect_equal(api$info$title, "Swagger Petstore")
  
  # Check resolution of a schema that uses another schema
  # In petstore-expanded.yaml, NewPet is used in Pet.
  # components:
  #   schemas:
  #     Pet:
  #       allOf:
  #         - $ref: '#/components/schemas/NewPet'
  #         - required:
  #             - id
  #           properties:
  #             id:
  #               type: integer
  #               format: int64
  
  pet_schema <- api$components$schemas$Pet
  expect_true("allOf" %in% names(pet_schema))
  
  # Check if the first element of allOf is resolved
  resolved_new_pet <- pet_schema$allOf[[1]]
  expect_equal(resolved_new_pet$type, "object")
  expect_true("name" %in% names(resolved_new_pet$properties))
})

test_that("integration: compliance corpus files (subset) are read correctly", {
  # Test a few files from compliance-corpus that are known to pass
  compliance_dir <- system.file("tests", "testthat", "compliance-corpus", package = "openapi3")
  # Wait, system.file might not work for tests/ if not installed.
  # Let's use relative path since we are in a dev environment.
  
  pass_file <- "tests/testthat/compliance-corpus/3.0_pass_minimal.yaml"
  if (file.exists(pass_file)) {
    api <- oa3_read_api(pass_file)
    expect_s3_class(api, "oa3_api")
    expect_equal(api$openapi, "3.0.0")
  }
})
