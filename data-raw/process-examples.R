# Script to curate OpenAPI example files for testing
# This processes the Mermade openapi3-examples submodule and creates:
# 1. A small public set in inst/extdata/examples (shipped to user)
# 2. A large private corpus in tests/testthat/compliance-corpus (local testing only)

# 1. Setup Directories
public_dir <- "inst/extdata/examples"
corpus_dir <- "tests/testthat/compliance-corpus"

message("Cleaning destination directories...")
unlink(public_dir, recursive = TRUE)
unlink(corpus_dir, recursive = TRUE)
dir.create(public_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(corpus_dir, recursive = TRUE, showWarnings = FALSE)

# 2. Find all spec files from the submodule
message("Finding example files in data-raw/openapi3-examples...")
all_files <- list.files(
  "data-raw/openapi3-examples",
  pattern = "\\.(yaml|yml|json)$",
  recursive = TRUE,
  full.names = TRUE
)

message(sprintf("Found %d files", length(all_files)))

# Filter out unwanted files
files <- all_files[
  !grepl("/malicious/", all_files) & # Exclude malicious examples
    !grepl("/\\.git/", all_files) & # Exclude git metadata
    !grepl("/gluecon/", all_files) & # Exclude long-path gluecon files
    !grepl("/-fragments/", all_files) & # Exclude fragments
    !grepl("/partial/", all_files) # Exclude partial examples
]

message(sprintf("After filtering: %d files to process", length(files)))

# 3. Define "Gold Standard" files to keep public
keep_public <- c(
  "petstore-expanded",
  "tictactoe",
  "api-with-examples",
  "uspto",
  "link-example"
)

# 4. Process files
copied_public <- 0
copied_corpus <- 0

for (f in files) {
  # Get path relative to submodule root
  rel_path <- sub("^data-raw/openapi3-examples/", "", f)

  # Replace directory separators with underscores to flatten structure
  flat_name <- gsub("/", "_", rel_path)

  # Ensure total path length is reasonable
  target_name <- flat_name
  if (nchar(target_name) > 90) {
    ext <- tools::file_ext(target_name)
    hash <- substr(digest::digest(target_name, algo = "md5"), 1, 8)
    prefix <- substr(target_name, 1, 20)
    target_name <- paste0(prefix, "_", hash, ".", ext)
  }

  # Determine if this file goes to public dir
  is_gold <- any(sapply(keep_public, function(x) {
    grepl(x, flat_name, ignore.case = TRUE)
  }))

  if (is_gold) {
    if (file.copy(f, file.path(public_dir, target_name), overwrite = TRUE)) {
      copied_public <- copied_public + 1
    }
  }

  # Always copy to corpus dir
  if (file.copy(f, file.path(corpus_dir, target_name), overwrite = TRUE)) {
    copied_corpus <- copied_corpus + 1
  }
}

# 5. Copy License
license_file <- "data-raw/openapi3-examples/LICENSE"
if (file.exists(license_file)) {
  file.copy(license_file, file.path(public_dir, "LICENSE"), overwrite = TRUE)
  file.copy(license_file, file.path(corpus_dir, "LICENSE"), overwrite = TRUE)
  message("✓ Copied LICENSE to both directories")
} else {
  warning("LICENSE file not found in submodule!")
}

message(sprintf("Processing complete!"))
message(sprintf("  - Public examples (shipped): %d", copied_public))
message(sprintf("  - Private corpus (testing): %d", copied_corpus))
