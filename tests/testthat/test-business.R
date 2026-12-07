test_registry_config <- function(values, eligible = seq_along(values)) {
  list(rule = list(field = "META.contact", reference = "registries/contacts/name", matching = "name"),
    field_values = function(field) {
      list(original = as.list(values), eligible = eligible, rows = seq_along(values) + 8L,
        sheet = "META", field = field, column = 4L)
    })
}

test_that("registry rules distinguish unknown and ambiguous names under the requested policy", {
  config <- test_registry_config(c("EXAMPLE Alice", "MARIN Alex", "Unknown Name", NA_character_), 1:3)
  records <- data.frame(name = c("Alice Example", "Alex Marin", "Alex Marin"))
  index <- form.model::build_lookup_index(records, "name", matching = "exact", ignore_case = FALSE)
  references <- setNames(list(index), config$rule$reference)

  findings <- registry_match(NULL, NULL, references, config)
  expect_identical(findings$row, c(10L, 11L))
  expect_identical(unlist(findings$value, use.names = FALSE), c("MARIN Alex", "Unknown Name"))
  expect_match(findings$message[[1L]], "Value has 2 matches in registry", fixed = TRUE)
  expect_match(findings$message[[2L]], "Value not found in registry", fixed = TRUE)
  expect_identical(index$matching, "exact")

  exact_config <- test_registry_config("Alice Example")
  exact_config$rule$matching <- "exact"
  exact_config$rule$ignore_case <- FALSE
  expect_identical(registry_lookup(index, exact_config$rule), index)
  expect_null(registry_match(NULL, NULL, references, exact_config))

  raw_references <- setNames(list(list(values = records$name)), config$rule$reference)
  expect_null(registry_match(NULL, NULL, raw_references, test_registry_config("EXAMPLE ALICE")))
})

test_that("registry rules distinguish empty fields, missing snapshots and malformed snapshots", {
  expect_null(registry_match(NULL, NULL, list(), test_registry_config(NA_character_, integer())))
  config <- test_registry_config("Alice Example")
  expect_error(registry_match(NULL, NULL, list(), config), "Missing registry snapshot",
    class = "validation_incomplete")
  malformed <- setNames(list(list(values = NULL)), config$rule$reference)
  expect_error(registry_match(NULL, NULL, malformed, config), "Registry snapshot needs values", fixed = TRUE)
})

test_that("an unresolved source declaration applies only when its worksheet is supplied", {
  config <- list(rule = list(sheet = "META", field = "META.contact", message = "Unresolved source"))
  expect_null(source_issue(NULL, list(), list(), config))
  issue <- expect_error(source_issue(NULL, list(META = matrix("value")), list(), config),
    "Unresolved source", class = "validation_incomplete")
  expect_identical(issue$sheet, "META")
  expect_identical(issue$field, "META.contact")
})
