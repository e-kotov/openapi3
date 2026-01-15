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

  # Internal function to resolve refs
  resolved <- .resolve_refs(spec, spec)

  # Check that Profile's user property now contains the User schema
  expect_equal(
    resolved$components$schemas$Profile$properties$user$type,
    "object"
  )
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

  # Should not error or infinite loop
  resolved <- .resolve_refs(spec, spec)
  
  # The first level should be resolved
  # resolved$components$schemas$Node$properties$child should be the Node object
  # But inside THAT, the child should be the original ref (to stop recursion)
  
  child_node <- resolved$components$schemas$Node$properties$child
  expect_equal(child_node$type, "object") # Resolved once
  
  grandchild_node <- child_node$properties$child
  expect_true("$ref" %in% names(grandchild_node)) # Stopped recursion
  expect_equal(grandchild_node$`$ref`, "#/components/schemas/Node")
})

test_that("ref resolution handles array indices (RFC 6901)", {
  spec <- list(
    list_items = list("a", "b", "c"),
    pointer = list("$ref" = "#/list_items/1") # Should point to "b" (0-based in JSON pointer, 1-based in R list index? No, JSON pointer is 0-based '1', so index 2)
    # Wait, my implementation uses `as.integer(part) + 1`. So "1" becomes 2. Correct.
  )
  
  resolved <- .resolve_refs(spec, spec)
  expect_equal(resolved$pointer, "b")
})