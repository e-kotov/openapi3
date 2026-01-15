# Product Guidelines

## Documentation & Prose Style
- **Tone:** Concise and pragmatic. Focus on "how-to" and practical utility.
- **Style:** Avoid excessive jargon. Use clear, direct language.
- **Introduction of Concepts:** Use an **Example-First** approach. Lead with code snippets showing concepts in action, then explain the mechanics.
- **Progression:** Employ **Progressive Disclosure**. Start with simple use cases and gradually introduce advanced features or complex configurations.
- **Example Quality:** Prioritize **Realistic Scenarios**. Use examples that mirror real-world API interactions (e.g., managing users, fetching actual resources) rather than abstract variables.

## Naming Conventions
- **Code:** Use `snake_case` for all exported functions, internal helpers, and variable names (e.g., `generate_client()`, `api_endpoint`).
- **Arguments:** Use `snake_case` for function arguments to remain idiomatic with the `tidyverse` and modern R standards.

## Visual Identity & Documentation Structure
- **Website:** Use a standard, clean `pkgdown` theme (e.g., the default Bootstrap theme). 
- **Consistency:** Maintain a moderate level of consistency. Ensure clear hierarchies and standard section headers across all function references and vignettes.
- **Standardization:** Rely on established R documentation patterns (roxygen2) to ensure the package feels native to the R ecosystem.
