test_that("oa3_read_api resolves references automatically", {
  spec_file <- tempfile(fileext = ".yaml")
  writeLines("
openapi: 3.0.0
info:
  title: Ref Test
  version: 1.0.0
paths: {}
components:
  schemas:
    Pet:
      type: object
      properties:
        name:
          type: string
    Dog:
      type: object
      properties:
        base:
          $ref: '#/components/schemas/Pet'
", spec_file)

  api <- oa3_read_api(spec_file)
  
  # Check if Dog's base property has the Pet schema (resolved)
  expect_equal(
    api$components$schemas$Dog$properties$base$type,
    "object"
  )
  expect_equal(
    api$components$schemas$Dog$properties$base$properties$name$type,
    "string"
  )
})

test_that("internal ref resolution works for simple schema", {
  spec <- list(
    openapi = "3.0.0",
    paths = list(),
    components = list(
      schemas = list(
        User = list(type = "object", properties = list(name = list(type = "string"))),
        Profile = list(
          type = "object",
          properties = list(
            user = list("$ref" = "#/components/schemas/User")
          )
        )
      )
    )
  )

  resolved <- .resolve_refs(spec, spec)

  expect_equal(
    resolved$components$schemas$Profile$properties$user$properties$name$type,
    "string"
  )
})

test_that("ref resolution handles circular references gracefully", {
  spec <- list(
    openapi = "3.0.0",
    components = list(
      schemas = list(
        Node = list(
          type = "object",
          properties = list(
            child = list("$ref" = "#/components/schemas/Node")
          )
        )
      )
    )
  )

  resolved <- .resolve_refs(spec, spec)
  
  child_node <- resolved$components$schemas$Node$properties$child
  expect_equal(child_node$type, "object")
  
  grandchild_node <- child_node$properties$child
  expect_true("$ref" %in% names(grandchild_node))
  expect_equal(grandchild_node$`$ref`, "#/components/schemas/Node")
})

test_that("ref resolution handles parameters", {
  spec <- list(
    openapi = "3.0.0",
    paths = list(
      "/items" = list(
        get = list(
          parameters = list(
            list("$ref" = "#/components/parameters/limit")
          )
        )
      )
    ),
    components = list(
      parameters = list(
        limit = list(
          name = "limit",
          "in" = "query",
          schema = list(type = "integer")
        )
      )
    )
  )

  resolved <- .resolve_refs(spec, spec)
  expect_equal(
    resolved$paths$"/items"$get$parameters[[1]]$name,
    "limit"
  )
})