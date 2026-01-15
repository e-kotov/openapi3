test_that("oa3_read_api can read from a URL", {
  skip_if_not_installed("httptest2")
  library(httptest2)

  spec_url <- "https://example.com/openapi.json"

  with_mock_api({
    api <- oa3_read_api(spec_url)
    expect_s3_class(api, "oa3_api")
    expect_equal(api$info$title, "Test API")
    expect_equal(api$.internal$origin, spec_url)
  })
})

test_that("oa3_read_api handles HTTP 404 error", {

  skip_if_not_installed("httptest2")

  library(httptest2)



  spec_url <- "https://example.com/not_found.json"



  with_mock_api({

    # We expect our code to throw a cli error when the status is 404

    expect_error(

      oa3_read_api(spec_url),

      "HTTP 404",

      class = "rlang_error"

    )

  })

})
