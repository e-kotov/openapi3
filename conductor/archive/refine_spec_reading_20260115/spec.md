# Track: Refine OpenAPI Specification Reading and Validation

## Specification

### Overview
This track focuses on making the initial entry point of the package, `oa3_read_api()`, more robust and feature-complete. Currently, it needs to handle a wider variety of OpenAPI 3.0/3.1 files, provide better error messages when things go wrong, and handle internal references ($ref) which are essential for any non-trivial API specification.

### Objectives
- **Robust Reading:** Support both local files and remote URLs seamlessly.
- **Format Detection:** Automatically detect if the source is JSON or YAML.
- **Error Reporting:** Use the `cli` package to provide actionable, well-formatted error messages.
- **Reference Resolution:** Resolve internal `$ref` pointers (e.g., `#/components/schemas/User`) within the same document to allow the client generator to access full schema definitions.

### Technical Details
- **Reading:** Use `httr2` or `curl` for fetching remote specs.
- **Parsing:** Use `jsonlite` for JSON and `yaml` for YAML.
- **Validation:** Perform basic structural checks to ensure the document is a valid OpenAPI 3.x spec.
- **$ref Resolution:** Implement a recursive function to traverse the list and replace `$ref` objects with their target content (or a proxy).

### Acceptance Criteria
- `oa3_read_api()` successfully reads valid specs from file paths and URLs.
- Invalid specs produce clear, descriptive errors via `cli`.
- Objects containing internal `$ref` have those references resolved to the correct underlying data.
- 80% test coverage for all new or modified logic.
