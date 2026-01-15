structure(
  list(
    url = "https://example.com/not_found.json",
    status_code = 404L,
    headers = list("Content-Type" = "application/json"),
    body = charToRaw('{"error": "Not Found"}')
  ),
  class = "httr2_response"
)
