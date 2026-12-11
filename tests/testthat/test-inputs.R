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
  expect_identical(run_ros_validation_batch(root, catalogues = NULL, country = "eu-france",
    year = 2024L, gear = "ps", dry_run = TRUE, version = "4.2.0"), selected)
  expect_error(run_ros_validation_batch(root, catalogues = NULL, dry_run = TRUE),
    "Supply an explicit ROS data-model version", fixed = TRUE)
  expect_error(find_ros_workbooks(root), "Supply an explicit ROS data-model version", fixed = TRUE)
  expect_error(find_ros_workbooks(root, version = "9.0.0"), "Unsupported ROS data-model version", fixed = TRUE)
  expect_error(find_ros_workbooks(root, gear = "other", version = "4.2.0"), "gear must be one or more", fixed = TRUE)
})

test_that("an unfiltered batch plans only the gear and version pairs found", {
  root <- withr::local_tempdir()
  paths <- c("2023/MUS/LL/v4.0.0/a.xlsx", "2024/EU-FRANCE/PS/v4.2.0/b.xlsx")
  input <- file.path(root, "inputs")
  for (path in file.path(input, paths)) {
    dir.create(dirname(path), recursive = TRUE)
    file.create(path)
  }
  local_mocked_bindings(catalogues_for_plans = function(...) list())
  batch <- create_ros_validation_batch_plan(input, catalogues = list(),
    output_directory = root, batch_name = "all")
  expect_identical(batch$files$relative, paths)
  expect_identical(batch$jobs$id, c("4.0.0-ll", "4.2.0-ps"))
  expect_identical(batch$metadata$filters, list(country = c("MUS", "EU-FRANCE"),
    year = c("2023", "2024"), gear = c("ll", "ps"), versions = c("4.0.0", "4.2.0")))
  expect_identical(scan_ros_inputs(input, NULL, year = 2024)$relative, paths[2])
  expect_error(create_ros_validation_batch_plan(input, year = 2020, catalogues = list()),
    "No workbooks match")
  expect_error(create_ros_validation_batch_plan(input, gear = "all"), "gear must be")
})

test_that("unsupported gears and versions identify the workbook paths", {
  input <- withr::local_tempdir()
  paths <- c("2024/MUS/XX/v4.0.0/a.xlsx", "2024/MUS/LL/v9.0.0/b.xlsx")
  for (path in file.path(input, paths)) {
    dir.create(dirname(path), recursive = TRUE)
    file.create(path)
  }
  for (path in paths)
    expect_error(create_ros_validation_batch_plan(input), path, fixed = TRUE)
})

test_that("the batch convenience function validates and reports selected workbooks", {
  root <- withr::local_tempdir()
  submission <- synthetic_ros_submission(root)
  batch <- run_ros_validation_batch(submission$input, submission$catalogues,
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
  plan <- create_ros_validation_batch_plan(input, versions = "4.2.0", gear = "ps",
    catalogues = list(), output = file.path(root, "ros-validation-2024-01-02T000000Z"))

  resource <- plan$resources[["4.2.0"]]
  saved <- readRDS(file.path(plan$directory, resource$file))
  expect_length(saved$references, 0L)
  expect_identical(plan$jobs$gear, "ps")
  expect_equal(nrow(plan$files), 0L)
})

test_that("a batch plan loads configured catalogues for the workbooks it selects", {
  root <- withr::local_tempdir()
  submission <- synthetic_ros_submission(root, from_rds = FALSE)
  batch <- create_ros_validation_batch_plan(submission$input, versions = submission$version,
    gear = submission$gear, catalogues = submission$catalogues,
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
  output <- file.path(root, output_name)

  expect_error(create_ros_validation_batch_plan(input, versions = "9.0.0"),
    "Unsupported form version", fixed = TRUE)
  expect_error(create_ros_validation_batch_plan(input, versions = "4.2.0", catalogues = root),
    "catalogues")
  expect_error(create_ros_validation_batch_plan(input, versions = "4.2.0",
    catalogues = list(), output = file.path(input, output_name)),
    "Batch output must be outside the input tree", fixed = TRUE)
  expect_error(create_ros_validation_batch_plan(input, versions = "4.2.0",
    catalogues = list(), output = file.path(root, "reports")),
    "Batch directory must be named ros-validation-", fixed = TRUE)
  dir.create(output)
  expect_error(create_ros_validation_batch_plan(input, versions = "4.2.0",
    catalogues = list(), output = output), "Batch directory already exists:", fixed = TRUE)
  expect_length(list.files(input, all.files = TRUE, no.. = TRUE), 0L)
})

test_that("workbook validation rejects bad arguments before creating any reports", {
  root <- withr::local_tempdir()
  output <- file.path(root, "reports")
  path <- file.path(root, "workbook.xlsx")
  plan <- load_ros_validation_plan("ps", "4.2.0")
  expect_error(validate_ros_workbook(path, output, plan, catalogues = root), "catalogues")
  expect_error(validate_ros_workbook(path, output, plan, catalogues = list()), "Missing catalogue lookup")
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

test_that("batch planning defaults to a timestamped directory under output", {
  root <- withr::local_tempdir()
  withr::local_dir(root)
  dir.create("inputs")
  plan <- create_ros_validation_batch_plan("inputs", versions = "4.2.0", gear = "ps",
    catalogues = list())
  expect_identical(dirname(plan$directory), file.path(normalizePath(root, winslash = "/"), "output"))
  expect_match(basename(plan$directory), "^ros-validation-[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{6}Z$")
  expect_true(file.exists(file.path(plan$directory, "plan.rds")))
})

test_that("custom batch names cannot escape the output directory or overwrite a batch", {
  root <- withr::local_tempdir()
  input <- file.path(root, "inputs")
  dir.create(input)
  output_directory <- file.path(root, "output")
  plan_batch <- function(...) create_ros_validation_batch_plan(input, versions = "4.2.0",
    catalogues = list(), ...)

  for (invalid_name in c("../other", "nested/batch", "nested\\batch", ".", "AUX")) {
    expect_error(plan_batch(output_directory = output_directory, batch_name = invalid_name),
      "batch_name must be a portable directory name", fixed = TRUE)
  }
  expect_error(plan_batch(batch_name = ""), "batch_name", fixed = TRUE)
  expect_error(plan_batch(output_directory = input, batch_name = "FR-2024"),
    "Batch output must be outside the input tree", fixed = TRUE)
  expect_false(file.exists(file.path(input, "FR-2024")))
  expect_error(plan_batch(output_directory = NA_character_, batch_name = "FR-2024"),
    "output_directory", fixed = TRUE)
  expect_error(plan_batch(output = file.path(root, "ros-validation-2024-01-02T000000Z"),
    batch_name = "FR-2024"), "Supply output or output_directory and batch_name separately", fixed = TRUE)

  existing_batch <- file.path(output_directory, "FR-2024")
  dir.create(existing_batch, recursive = TRUE)
  saved_result <- file.path(existing_batch, "result.txt")
  writeLines("previous result", saved_result)
  expect_error(plan_batch(output_directory = output_directory, batch_name = "FR-2024"),
    "Batch directory already exists", fixed = TRUE)
  expect_identical(readLines(saved_result), "previous result")
})
