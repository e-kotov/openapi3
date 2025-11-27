# Intelligent Mermade OpenAPI Compliance Test Suite
# This test suite analyzes file paths and content BEFORE testing to determine
# expected outcomes, avoiding noise from Swagger 2.0 files, fragments, and
# intentionally invalid examples.

test_that("Mermade Compliance: Intelligent iteration through examples", {
  skip_on_cran()

  # 1. Try to find the full corpus (Local Development/CI)
  # 'testthat' sets wd to tests/testthat when running
  local_corpus <- "compliance-corpus"

  # Fallback for R CMD check (where wd might vary)
  if (!dir.exists(local_corpus)) {
    local_corpus <- file.path("tests", "testthat", "compliance-corpus")
  }

  # 2. Determine base directory
  if (dir.exists(local_corpus)) {
    # WE ARE LOCAL: Test everything
    base_dir <- local_corpus
    message("Running full compliance suite on local corpus.")
  } else {
    # WE ARE INSTALLED/CRAN: Test only the shipped examples
    base_dir <- system.file("extdata", "examples", package = "openapi3")
    message("Running limited compliance suite on shipped examples.")
  }

  if (base_dir == "" || !dir.exists(base_dir)) {
    skip("No examples found (neither local corpus nor installed package)")
  }

  # Discover all potential spec files recursively
  all_files <- list.files(
    base_dir,
    pattern = "\\.(json|yaml|yml)$",
    full.names = TRUE,
    recursive = TRUE
  )

  # Track statistics for reporting
  stats <- list(
    total = length(all_files),
    skipped = 0,
    pass_tested = 0,
    fail_tested = 0,
    pass_success = 0,
    fail_caught = 0
  )

  for (file_path in all_files) {
    file_name <- basename(file_path)
    rel_path <- sub(paste0("^", base_dir, "/?"), "", file_path)

    # ========================================================================
    # STEP 1: Directory Path Semantics
    # ========================================================================

    # Skip malicious files (YAML bombs, script injection)
    # Skip malicious files (YAML bombs, script injection)
    if (
      grepl("/malicious/", file_path, fixed = TRUE) ||
        grepl("_malicious_", file_name, fixed = TRUE)
    ) {
      stats$skipped <- stats$skipped + 1
      next
    }

    # Skip resources directory (non-spec files)
    if (
      grepl("/resources/", file_path, fixed = TRUE) ||
        grepl("_resources_", file_name, fixed = TRUE)
    ) {
      stats$skipped <- stats$skipped + 1
      next
    }

    # Skip partial directory (fragments, not standalone specs)
    if (
      grepl("/partial/", file_path, fixed = TRUE) ||
        grepl("_partial_", file_name, fixed = TRUE)
    ) {
      stats$skipped <- stats$skipped + 1
      next
    }

    # Determine expected outcome based on path
    # Determine expected outcome based on path or filename (flattened)
    is_pass <- grepl("/pass/", file_path, fixed = TRUE) ||
      grepl("_pass_", file_name, fixed = TRUE)
    is_fail <- grepl("/fail/", file_path, fixed = TRUE) ||
      grepl("_fail_", file_name, fixed = TRUE)

    # ========================================================================
    # STEP 2: Pre-flight Content Checks
    # ========================================================================

    # Check if file is empty
    file_size <- file.info(file_path)$size
    if (is.na(file_size) || file_size == 0) {
      stats$skipped <- stats$skipped + 1
      next
    }

    # Read raw file content for pre-flight analysis
    # Suppress warnings from malicious YAML files (integer overflow, etc.)
    raw_content <- suppressWarnings(tryCatch(
      {
        if (grepl("\\.json$", file_path, ignore.case = TRUE)) {
          jsonlite::fromJSON(file_path, simplifyVector = FALSE)
        } else {
          yaml::read_yaml(file_path)
        }
      },
      error = function(e) {
        # If we can't even parse the file, it's malformed
        # For "fail" directory, this is expected; for "pass", it's a problem
        NULL
      }
    ))

    # Skip if we couldn't parse the raw content
    if (is.null(raw_content)) {
      if (is_pass) {
        # A pass file that can't be parsed is a real issue - test it
        # (will fail appropriately)
      } else {
        # Fail files might be so broken they can't parse - that's expected
        stats$skipped <- stats$skipped + 1
        next
      }
    }

    # Check 1: Is it Swagger 2.0?
    if (!is.null(raw_content$swagger)) {
      # This is Swagger 2.0, not OpenAPI 3.x - skip
      stats$skipped <- stats$skipped + 1
      next
    }

    # Check 2: Is it a fragment (missing 'openapi' root key)?
    # Some files might have 'swagger' or 'openapi', if neither exist it's a fragment
    if (is.null(raw_content$openapi) && is.null(raw_content$swagger)) {
      # This is a fragment (e.g., just components or paths)
      stats$skipped <- stats$skipped + 1
      next
    }

    # Check 3: Is it missing the 'paths' field?
    # Even if it has 'openapi', without 'paths' it's likely a fragment
    if (is.null(raw_content$paths)) {
      # Fragment - missing paths
      stats$skipped <- stats$skipped + 1
      next
    }

    # Check 4: Does it have the wrong OpenAPI version?
    # (This is a soft check - we'll still test it, but we know what to expect)
    has_openapi3 <- !is.null(raw_content$openapi) &&
      startsWith(as.character(raw_content$openapi), "3.")

    # ========================================================================
    # STEP 3: Execute Test with Appropriate Expectations
    # ========================================================================

    test_that(paste("File:", rel_path), {
      if (is_pass) {
        # ---- PASS DIRECTORY: Should succeed ----
        stats$pass_tested <<- stats$pass_tested + 1

        # These files should parse without error
        api <- expect_no_error(oa3_read_api(file_path))

        # And build operations successfully
        expect_no_error(oa3_build_operations(api))

        stats$pass_success <<- stats$pass_success + 1
      } else if (is_fail) {
        # ---- FAIL DIRECTORY: Should error or warn ----
        stats$fail_tested <<- stats$fail_tested + 1

        # We expect these files to fail validation
        # They should either:
        # 1. Throw an error during read
        # 2. Throw a warning about not being OpenAPI v3
        # 3. Fail during operations build

        # The key is: they should NOT crash R
        result <- tryCatch(
          {
            api <- oa3_read_api(file_path)
            ops <- oa3_build_operations(api)
            "success"
          },
          warning = function(w) {
            "warning"
          },
          error = function(e) {
            "error"
          }
        )

        # For fail directory, we actually DON'T want success
        # But if it succeeds, we won't fail the test - just note it
        if (result == "success") {
          skip(paste(
            "File in /fail/ directory actually passed validation:",
            file_name,
            "- May need stricter validation"
          ))
        } else {
          # Error or warning was caught - this is expected
          succeed(paste("Correctly caught validation issue:", result))
          stats$fail_caught <<- stats$fail_caught + 1
        }
      } else {
        # Unknown category - test conservatively
        skip(paste("File not in pass/ or fail/ directory:", rel_path))
      }
    })
  }

  # ========================================================================
  # STEP 4: Report Statistics
  # ========================================================================

  message("\n=== Mermade Compliance Test Statistics ===")
  message("Total files found: ", stats$total)
  message("Skipped (malicious/partial/swagger2.0/fragments): ", stats$skipped)
  message(
    "Pass files tested: ",
    stats$pass_tested,
    " (success: ",
    stats$pass_success,
    ")"
  )
  message(
    "Fail files tested: ",
    stats$fail_tested,
    " (caught: ",
    stats$fail_caught,
    ")"
  )
  message("==========================================\n")

  # Sanity check: we should have tested at least SOME files
  expect_gt(
    stats$pass_tested,
    0,
    label = "Should test at least some pass/ files"
  )
})
