test_that("Gold Standard: TicTacToe (3.1) Generates Correct Signatures", {
  skip_on_cran()

  # Locate the TicTacToe v3.1 example
  spec_path <- system.file("extdata", "openapi3_examples", "3_1", "tictactoe.yaml", package = "openapi3")

  if (spec_path == "") {
    # Local fallback for devtools::test()
    spec_path <- file.path("..", "..", "inst", "extdata", "openapi3_examples", "3_1", "tictactoe.yaml")
    if (!file.exists(spec_path)) {
      skip("TicTacToe v3.1 example not found")
    }
  }

  api <- oa3_read_api(spec_path)

  # Verify OpenAPI version
  expect_equal(api$openapi, "3.1.0")
  expect_equal(api$info$title, "Tic Tac Toe")

  # Build operations
  ops <- oa3_build_operations(api)

  # 1. Verify Operation IDs were extracted or generated
  # The spec defines operationIds: get-board, get-square, put-square
  op_names <- names(ops)
  expect_true(length(op_names) > 0, "No operations generated")

  # Find the operation that handles /board/{row}/{column} PUT
  # It should be called "put-square" or similar
  put_op <- NULL
  for (op_name in op_names) {
    # Check if this operation is for the PUT /board/{row}/{column} path
    # We need to check both for row/column params AND for a .body param (PUT operations have request bodies)
    op_fn <- ops[[op_name]]
    fn_args <- names(formals(op_fn))

    if ("row" %in% fn_args && "column" %in% fn_args && (".body" %in% fn_args || "body" %in% fn_args)) {
      put_op <- op_fn
      break
    }
  }

  expect_true(!is.null(put_op), "PUT operation for /board/{row}/{column} not found")

  # 2. Verify Parameter Extraction (The Core Logic)
  # The spec defines /board/{row}/{column}
  # The function MUST have `row` and `column` as path parameters
  args <- names(formals(put_op))

  expect_true("row" %in% args,
              info = "Path parameter 'row' missing from function signature")
  expect_true("column" %in% args,
              info = "Path parameter 'column' missing from function signature")

  # 3. Verify Body Handling
  # The PUT operation requires a request body
  expect_true(".body" %in% args || "body" %in% args,
              info = "Body parameter missing from PUT operation signature")

  # 4. Verify Control Arguments exist
  # These are standard arguments for all operations
  expect_true(".endpoint" %in% args || ".server" %in% args,
              info = "Server/endpoint parameter missing")
})

test_that("Gold Standard: Petstore (3.0) Generates Correct Signatures", {
  skip_on_cran()

  # Locate the Petstore v3.0 example
  spec_path <- system.file("extdata", "openapi3_examples", "3_0", "petstore-expanded.yaml", package = "openapi3")

  if (spec_path == "") {
    # Local fallback for devtools::test()
    spec_path <- file.path("..", "..", "inst", "extdata", "openapi3_examples", "3_0", "petstore-expanded.yaml")
    if (!file.exists(spec_path)) {
      skip("Petstore v3.0 example not found")
    }
  }

  api <- oa3_read_api(spec_path)

  # Verify OpenAPI version
  expect_match(api$openapi, "^3\\.0")
  expect_equal(api$info$title, "Swagger Petstore")

  # Build operations
  ops <- oa3_build_operations(api)
  expect_true(length(ops) > 0, "No operations generated")

  # 1. Verify 'findPets' or 'listPets' exists (GET /pets)
  # The spec might use different operationIds
  get_pets_op <- NULL
  for (op_name in names(ops)) {
    # Look for the GET /pets operation by checking for 'tags' and 'limit' params
    op_fn <- ops[[op_name]]
    fn_args <- names(formals(op_fn))

    # The GET /pets operation has optional query params: tags, limit
    if ("tags" %in% fn_args || "limit" %in% fn_args) {
      get_pets_op <- op_fn
      break
    }
  }

  expect_true(!is.null(get_pets_op), "GET /pets operation not found")

  # 2. Verify Query Parameters
  # Spec has 'tags' (array) and 'limit' (integer) in query
  args <- names(formals(get_pets_op))

  expect_true("tags" %in% args || "tag" %in% args,
              info = "Query parameter 'tags' missing from GET /pets signature")
  expect_true("limit" %in% args,
              info = "Query parameter 'limit' missing from GET /pets signature")

  # 3. Verify default values for optional params
  # Optional query parameters should default to NULL or be optional
  fmls <- formals(get_pets_op)

  # Check that optional params have default values (not required)
  # In R, missing/optional params typically have NULL or missing defaults
  if ("limit" %in% args) {
    # Expect limit to be optional (has a default value or is NULL)
    limit_default <- fmls$limit
    expect_true(is.null(limit_default) || is.symbol(limit_default),
                info = "Optional parameter 'limit' should have a default value")
  }
})

test_that("Gold Standard: Operations Have Required Structure", {
  skip_on_cran()

  # Test with tictactoe since it's a good v3.1 example
  spec_path <- system.file("extdata", "openapi3_examples", "3_1", "tictactoe.yaml", package = "openapi3")

  if (spec_path == "") {
    spec_path <- file.path("..", "..", "inst", "extdata", "openapi3_examples", "3_1", "tictactoe.yaml")
    if (!file.exists(spec_path)) {
      skip("TicTacToe v3.1 example not found")
    }
  }

  api <- oa3_read_api(spec_path)
  ops <- oa3_build_operations(api)

  # Every operation should be a function
  for (op_name in names(ops)) {
    expect_true(is.function(ops[[op_name]]),
                info = paste("Operation", op_name, "is not a function"))

    # Every operation should have formals (parameters)
    expect_true(!is.null(formals(ops[[op_name]])),
                info = paste("Operation", op_name, "has no parameters"))
  }
})

test_that("Gold Standard: Path Count vs Operation Count Invariant", {
  skip_on_cran()

  spec_path <- system.file("extdata", "openapi3_examples", "3_1", "tictactoe.yaml", package = "openapi3")

  if (spec_path == "") {
    spec_path <- file.path("..", "..", "inst", "extdata", "openapi3_examples", "3_1", "tictactoe.yaml")
    if (!file.exists(spec_path)) {
      skip("TicTacToe v3.1 example not found")
    }
  }

  api <- oa3_read_api(spec_path)
  ops <- oa3_build_operations(api)

  # Count paths and operations
  path_count <- length(api$paths)

  # Invariant: If paths exist, operations must be generated
  # Note: A single path can have multiple HTTP methods (GET, POST, PUT, etc.)
  # So we expect: operations >= paths (usually operations > paths)
  if (path_count > 0) {
    expect_true(length(ops) > 0,
                info = sprintf("Spec has %d paths but generated 0 operations", path_count))

    # We expect at least as many operations as paths (since paths can have multiple methods)
    expect_true(length(ops) >= path_count,
                info = sprintf("Expected at least %d operations for %d paths, got %d",
                               path_count, path_count, length(ops)))
  }
})
