test_that("oa3_paginate works with page_param", {
  skip_if_not_installed("httr2")

  # Mock function for page_param
  mock_cb <- function(req) {
    url <- req$url

    if (grepl("page=1", url) || !grepl("page=", url)) {
      httr2::response(
        status = 200,
        body = charToRaw('[{"id": 1}]'),
        headers = list("Content-Type" = "application/json")
      )
    } else if (grepl("page=2", url)) {
      httr2::response(
        status = 200,
        body = charToRaw('[{"id": 2}]'),
        headers = list("Content-Type" = "application/json")
      )
    } else {
      # Empty list stops the iteration
      httr2::response(
        status = 200,
        body = charToRaw('[]'),
        headers = list("Content-Type" = "application/json")
      )
    }
  }

  httr2::with_mocked_responses(mock_cb, {
    req <- httr2::request("http://example.com/items")

    resps <- oa3_paginate(req, method = "page_param")
    expect_length(resps, 3)

    # Check bodies
    b1 <- httr2::resp_body_json(resps[[1]])
    expect_equal(b1[[1]]$id, 1)

    b2 <- httr2::resp_body_json(resps[[2]])
    expect_equal(b2[[1]]$id, 2)

    b3 <- httr2::resp_body_json(resps[[3]])
    expect_length(b3, 0)
  })
})

test_that("oa3_paginate works with link_header", {
  skip_if_not_installed("httr2")

  mock_cb <- function(req) {
    url <- req$url
    if (grepl("/items$", url)) {
      httr2::response(
        status = 200,
        body = charToRaw('[{"id": 1}]'),
        headers = list(
          "Content-Type" = "application/json",
          "Link" = '<http://example.com/items?page=2>; rel="next"'
        )
      )
    } else if (grepl("page=2", url)) {
      httr2::response(
        status = 200,
        body = charToRaw('[{"id": 2}]'),
        headers = list("Content-Type" = "application/json")
        # No link header means stop
      )
    } else {
      httr2::response(status = 404)
    }
  }

  httr2::with_mocked_responses(mock_cb, {
    req <- httr2::request("http://example.com/items")

    resps <- oa3_paginate(req, method = "link_header")
    expect_length(resps, 2)

    expect_equal(httr2::resp_body_json(resps[[1]])[[1]]$id, 1)
    expect_equal(httr2::resp_body_json(resps[[2]])[[1]]$id, 2)
  })
})

test_that("Generated client supports pagination", {
  skip_if_not_installed("httr2")

  # 1. Define minimal spec
  spec <- list(
    openapi = "3.0.0",
    info = list(title = "Test API", version = "1.0.0"),
    paths = list(
      "/items" = list(
        get = list(
          operationId = "getItems",
          parameters = list(
            list(name = "page", `in` = "query", schema = list(type = "integer"))
          ),
          responses = list(
            "200" = list(description = "OK")
          )
        )
      )
    )
  )
  spec_file <- tempfile(fileext = ".json")
  jsonlite::write_json(spec, spec_file, auto_unbox = TRUE)

  # 2. Generate client
  client_file <- tempfile(fileext = ".R")
  oa3_generate_client(spec_file, client_file)
  source(client_file, local = TRUE)

  # 3. Mock API
  mock_cb <- function(req) {
    url <- req$url
    if (grepl("page=1", url) || !grepl("page=", url)) {
      httr2::response(
        status = 200,
        body = charToRaw('[1]'),
        headers = list("Content-Type" = "application/json")
      )
    } else if (grepl("page=2", url)) {
      httr2::response(
        status = 200,
        body = charToRaw('[2]'),
        headers = list("Content-Type" = "application/json")
      )
    } else {
      httr2::response(
        status = 200,
        body = charToRaw('[]'),
        headers = list("Content-Type" = "application/json")
      )
    }
  }

  # 4. Call client
  httr2::with_mocked_responses(mock_cb, {
    # We need to pass .paginate = "page_param"
    # Also need to set .server because the spec doesn't have one
    resps <- getItems(.paginate = "page_param", .server = "http://example.com")
    expect_length(resps, 3)
    expect_equal(resps[[1]][[1]], 1)
    expect_equal(resps[[2]][[1]], 2)
  })
})
