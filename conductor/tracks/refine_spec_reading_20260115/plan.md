# Implementation Plan - Refine OpenAPI Specification Reading and Validation

## Phase 1: Robust Reading & Error Reporting [checkpoint: 528336b]

### Infrastructure & Errors
- [x] Task: Research and define error reporting structure (using `cli`) (ecaef5e)
    - [x] Write Tests
    - [x] Implement `cli`-based error wrappers in `utils.R` or `read_api.R`
- [x] Task: Implement URL reading support in `oa3_read_api()` (c9b334d)
    - [x] Write Tests
    - [x] Integrate `httr2::request()` and `httr2::req_perform()` for fetching remote URLs
- [x] Task: Implement format detection and robust parsing (7dd041e)
    - [x] Write Tests
    - [x] Update `oa3_read_api()` to try parsing as JSON, then YAML, or based on file extension/Content-Type
- [x] Task: Conductor - User Manual Verification 'Robust Reading & Error Reporting' (Protocol in workflow.md) (528336b)

## Phase 2: Internal Reference ($ref) Resolution [checkpoint: 3e3f08c]

### Reference Logic
- [x] Task: Design the `$ref` resolution strategy
    - [x] Write Tests for a minimal resolver
    - [x] Implement a recursive crawler in `utils.R` to identify `$ref` fields
- [x] Task: Implement internal reference resolution for components
    - [x] Write Tests with nested schemas
    - [x] Implement resolution for `#/components/schemas/`
    - [x] Implement resolution for `#/components/parameters/`
- [x] Task: Conductor - User Manual Verification 'Internal Reference ($ref) Resolution' (Protocol in workflow.md) (3e3f08c)

## Phase 3: Validation and Final Integration [checkpoint: 6f93178]

### Polish & Integration
- [x] Task: Add basic structural validation for OpenAPI 3.0/3.1 (06cb2d8)
    - [x] Write Tests with missing required fields (e.g., `openapi`, `info`, `paths`)
    - [x] Implement `oa3_validate_spec()` internal helper
- [x] Task: Integration testing with complex examples (78f3f15)
    - [x] Write Tests using existing files in `inst/extdata/openapi3_examples/`
    - [x] Verify complete spec objects are correctly formed after reading and resolution
- [x] Task: Conductor - User Manual Verification 'Validation and Final Integration' (Protocol in workflow.md) (6f93178)
