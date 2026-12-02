test_that("workbook discovery intersects gear, year, country and version filters", {
  root <- withr::local_tempdir()
  relative <- c("2024/EU-FRANCE/PS/v4.2.0/match.XLSX", "2024/EU-FRANCE/PS/v4.2.0/~$lock.xlsx",
    "2024/EU-FRANCE/PS/v4.1.0/old.xlsx", "2024/EU-FRANCE/LL/v4.2.0/longline.xlsx",
    "2024/MUS/PS/v4.2.0/other-country.xlsx", "2023/EU-FRANCE/PS/v4.2.0/other-year.xlsx",
    "unknown.xlsx")
  for (path in file.path(root, relative)) {
    dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
    file.create(path)
  }

  selected <- find_ros_workbooks(root, country = "eu-france", year = 2024L,
    gear = "ps", version = "4.2.0")
  expect_identical(selected$relative, relative[[1L]])
  expect_identical(selected$gear, "ps")
  expect_identical(run_ros_validation_batch(root, references = NULL, country = "eu-france",
    year = 2024L, gear = "ps", dry_run = TRUE, version = "4.2.0"), selected)
  expect_error(run_ros_validation_batch(root, references = NULL, dry_run = TRUE),
    "Supply an explicit ROS data-model version", fixed = TRUE)
  expect_error(find_ros_workbooks(root), "Supply an explicit ROS data-model version", fixed = TRUE)
  expect_error(find_ros_workbooks(root, version = "9.0.0"), "Unsupported ROS data-model version", fixed = TRUE)
  expect_error(find_ros_workbooks(root, gear = "other", version = "4.2.0"), "gear must be all", fixed = TRUE)
})

test_that("the batch convenience function validates and reports selected workbooks", {
  root <- withr::local_tempdir()
  submission <- synthetic_ros_submission(root)
  batch <- run_ros_validation_batch(submission$input, submission$references,
    output = file.path(root, "reports"), gear = submission$gear, version = submission$version,
    report_filename = "form-report.html")
  reports <- list.files(file.path(batch, "reports"), pattern = "^form-report[.]html$", recursive = TRUE)
  individual <- reports[endsWith(reports, "synthetic.xlsx/form-report.html")]
  expect_length(individual, 1L)
  expect_true(file.exists(file.path(batch, "reports", dirname(individual), "findings.csv")))
  expect_true(file.exists(file.path(batch, "plan.rds")))
})

test_that("planning an empty batch does not fetch configured catalogues", {
  root <- withr::local_tempdir()
  input <- file.path(root, "forms")
  dir.create(input)
  catalogue_path <- file.path(root, "catalogues-sources.yaml")
  writeLines(c('schema_version: "1.0.0"', 'catalogues:',
    '  code_lists: {url: missing-code-lists}'), catalogue_path)
  plan <- create_ros_validation_batch_plan(input, versions = "4.2.0", gear = "ps",
    references_configuration = catalogue_path, output = file.path(root, "ros-validation-2024-01-02T000000Z"))

  resource <- plan$resources[["4.2.0"]]
  saved <- readRDS(file.path(plan$directory, resource$file))
  expect_length(saved$references, 0L)
  expect_identical(plan$jobs$gear, "ps")
  expect_equal(nrow(plan$files), 0L)
})

test_that("a batch plan loads configured catalogues for the workbooks it selects", {
  root <- withr::local_tempdir()
  submission <- synthetic_ros_submission(root, snapshot = FALSE)
  batch <- create_ros_validation_batch_plan(submission$input, versions = submission$version,
    gear = submission$gear, references_configuration = submission$configuration,
    output = file.path(root, "ros-validation-2024-01-02T000000Z"))

  resource <- readRDS(file.path(batch$directory, batch$resources[[submission$version]]$file))
  expect_identical(batch$files$relative, "2024/EU-FRANCE/PS/v4.2.0/synthetic.xlsx")
  countries <- resource$references[["code_lists/refs_admin.countries/code"]]
  expect_identical(form.model::find_matching_row_indices(countries, "FRA"), list(1L))
})

test_that("batch planning rejects invalid versions, snapshots and output locations", {
  root <- withr::local_tempdir()
  input <- file.path(root, "inputs")
  dir.create(input)
  output_name <- "ros-validation-2024-01-02T000000Z"
  references_file <- file.path(root, "references.txt")
  writeLines("not a snapshot directory", references_file)
  output <- file.path(root, output_name)

  expect_error(create_ros_validation_batch_plan(input, versions = "9.0.0"),
    "Supply supported model versions explicitly", fixed = TRUE)
  expect_error(create_ros_validation_batch_plan(input, versions = "4.2.0"),
    "Supply reference directories", fixed = TRUE)
  expect_error(create_ros_validation_batch_plan(input, versions = c("4.1.0", "4.2.0"),
    references_snapshot = c("4.2.0" = root)), "References must cover every selected version", fixed = TRUE)
  expect_error(create_ros_validation_batch_plan(input, versions = "4.2.0",
    references_snapshot = references_file), "References must be directories", fixed = TRUE)
  expect_error(create_ros_validation_batch_plan(input, versions = "4.2.0",
    references_snapshot = root, output = file.path(input, output_name)),
    "Batch output must be outside the input tree", fixed = TRUE)
  expect_error(create_ros_validation_batch_plan(input, versions = "4.2.0",
    references_snapshot = root, output = file.path(root, "reports")),
    "Batch directory must be named ros-validation-", fixed = TRUE)
  dir.create(output)
  expect_error(create_ros_validation_batch_plan(input, versions = "4.2.0",
    references_snapshot = root, output = output), "Batch directory already exists:", fixed = TRUE)
  expect_length(list.files(input, all.files = TRUE, no.. = TRUE), 0L)
})

test_that("workbook validation rejects bad arguments before creating any reports", {
  root <- withr::local_tempdir()
  output <- file.path(root, "reports")
  path <- file.path(root, "workbook.xlsx")
  plan <- load_ros_validation_plan("ps", "4.2.0")
  configuration <- file.path(root, "catalogues-sources.yaml")

  expect_error(validate_ros_workbook(path, output, plan, references_configuration = configuration),
    "references_configuration must be an existing YAML file", fixed = TRUE)
  expect_error(validate_ros_workbook(path, output, plan, references_snapshot = root, references = list()),
    "Supply references, references_configuration or references_snapshot separately", fixed = TRUE)
  expect_error(validate_ros_workbook(path, output, plan, report_filename = "../index.html"),
    "report_filename must be a plain .html filename", fixed = TRUE)
  expect_error(validate_ros_workbook(path, output, plan = list()),
    "plan must come from load_ros_validation_plan()", fixed = TRUE)
  expect_error(validate_ros_workbook(path, output, plan, log = NULL),
    "log must be a function", fixed = TRUE)
  expect_false(file.exists(output))
  dir.create(output)
  expect_error(validate_ros_workbook(path, output, plan), "Output directory already exists:", fixed = TRUE)
  expect_length(list.files(output, all.files = TRUE, no.. = TRUE), 0L)
})
