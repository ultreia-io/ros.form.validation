test_that("each supported gear and version loads its rules and catalogue lookups", {
  for (gear in ros.form.model::ROS_AVAILABLE_GEARS) {
    for (version in ros.form.model::ROS_AVAILABLE_FORM_VERSIONS) {
      validation_plan <- load_ros_validation_plan(gear, version)
      expect_s3_class(validation_plan, "validation_plan")
      expect_identical(validation_plan$rules_version, "1.0.0")
      identity <- form.model::get_form_metadata(validation_plan$model)$form
      expect_identical(identity$id, gear)
      expect_identical(identity$version, version)
      lookups <- attr(validation_plan$model, "reference_lookups", exact = TRUE)
      expect_true("code_lists/refs_admin.countries/code" %in% names(lookups))
    }
  }
})

test_that("validating a workbook reports an unknown country in META", {
  root <- withr::local_tempdir()
  submission <- synthetic_ros_submission(root)
  references <- submission$catalogues
  countries <- references[["code_lists/refs_admin.countries/code"]]
  expect_identical(countries$values, "FRA")

  report_directory <- file.path(root, "report")
  result <- validate_ros_workbook(submission$workbook, report_directory, submission$plan,
    catalogues = references, source = "submitted-form.xlsx", standalone = FALSE, log = function(...) NULL)
  report <- paste(readLines(file.path(report_directory, "index.html"), warn = FALSE), collapse = "\n")
  heading <- paste("ROS validation report -", submission$gear, submission$version, "- submitted-form.xlsx")
  expect_match(report, paste0("<h1>", heading, "</h1>"), fixed = TRUE)
  expect_match(report, paste0("<title>", heading, "</title>"), fixed = TRUE)
  expect_identical(result$status, "invalid")
  country <- subset(result$findings, sheet == "META" & field == "META.reporting_country_code")
  expect_equal(nrow(country), 1L)
  expect_identical(country$severity, "error")
  expect_identical(country$value[[1L]], "ZZZ")
  expect_equal(country$row, 20L)
  expect_equal(country$column, 4L)
  expect_true(all(file.exists(file.path(report_directory,
    c("index.html", "findings.csv", "summary.csv")))))
})

test_that("a batch publication links to its individual report and opens locally", {
  root <- withr::local_tempdir()
  submission <- synthetic_ros_submission(root)
  batch <- create_ros_validation_batch_plan(submission$input, catalogues = submission$catalogues,
    meta_as_warnings = FALSE,
    output_directory = file.path(root, "output"), batch_name = "FR-2024")
  expect_identical(
    normalizePath(batch$directory, winslash = "/", mustWork = TRUE),
    normalizePath(file.path(root, "output", "FR-2024"), winslash = "/", mustWork = TRUE)
  )
  expect_identical(read_ros_validation_batch_plan(batch$directory)$id, batch$id)
  validate_ros_batch(batch)
  write_ros_batch_reports(batch)
  expect_no_message(publication <- prepare_ros_batch_publication(batch), message = "REPORT READY")

  index <- file.path(publication, "index.html")
  leaf_reports <- list.files(publication, pattern = "^findings[.]csv$",
    recursive = TRUE, full.names = TRUE)
  expect_true(file.exists(index))
  expect_length(leaf_reports, 1L)
  individual <- file.path(dirname(leaf_reports), "index.html")
  aggregate_inputs <- utils::read.csv(file.path(publication, "files.csv"))
  expect_identical(aggregate_inputs$input,
    "2024/EU-FRANCE/PS/v4.2.0/synthetic.xlsx")
  linked_report <- file.path(publication, aggregate_inputs$report)
  expect_identical(
    normalizePath(linked_report, winslash = "/", mustWork = TRUE),
    normalizePath(individual, winslash = "/", mustWork = TRUE)
  )
  expect_identical(aggregate_inputs$status, "invalid")
  expect_true(file.exists(individual))

  # Keep the publication checks active during CRAN checks without starting a server.
  if (identical(Sys.getenv("NOT_CRAN"), "true")) {
    withr::local_options(browser = function(url) invisible(NULL))
    preview <- suppressMessages(preview_ros_validation_report(directory = publication))
    on.exit(preview$stop_server(), add = TRUE)
    expect_identical(preview$host, "127.0.0.1")
    expect_match(preview$url, "/index[.]html$")
  }
})

test_that("a workbook and saved batch use configured catalogues in memory", {
  root <- withr::local_tempdir()
  submission <- synthetic_ros_submission(root, from_rds = FALSE)
  workbook_directory <- normalizePath(dirname(submission$workbook), winslash = "/", mustWork = TRUE)
  report_root <- file.path(workbook_directory, "output")
  report_directory <- create_ros_validation_output_path(submission$workbook)
  expect_identical(dirname(report_directory), report_root)
  expect_match(basename(report_directory), "^synthetic-[0-9]{8}T[0-9]{6}Z$")
  expect_false(dir.exists(report_directory))

  result <- validate_ros_workbook(submission$workbook, plan = submission$plan,
    catalogues = submission$catalogues, log = function(...) NULL)
  report_directories <- list.dirs(report_root, recursive = FALSE)
  expect_length(report_directories, 1L)
  expect_match(basename(report_directories), "^synthetic-[0-9]{8}T[0-9]{6}Z$")
  expect_true(file.exists(file.path(report_directories, "index.html")))
  country <- subset(result$findings, field == "META.reporting_country_code")
  expect_identical(result$status, "invalid")
  expect_identical(country$value[[1L]], "ZZZ")
  expect_false(dir.exists(file.path(root, "references")))

  batch <- create_ros_validation_batch_plan(submission$input, versions = submission$version,
    gear = submission$gear, meta_as_warnings = FALSE,
    catalogues = submission$catalogues,
    output = file.path(root, "ros-validation-2024-01-02T000000Z"))
  unlink(c(submission$configuration, file.path(root, c("code-lists", "registries"))),
    recursive = TRUE)
  saved_plan <- read_ros_validation_batch_plan(batch$directory)
  resource <- saved_plan$resources[[submission$version]]
  saved_references <- readRDS(file.path(saved_plan$directory, resource$file))$references
  expect_identical(saved_references[["code_lists/refs_admin.countries/code"]]$values, "FRA")
  validate_ros_batch(saved_plan)
  write_ros_batch_reports(saved_plan)
  publication <- prepare_ros_batch_publication(saved_plan)
  expect_identical(utils::read.csv(file.path(publication, "files.csv"))$status, "invalid")
})

test_that("prepared and serialized catalogues give equivalent validation findings", {
  root <- withr::local_tempdir()
  submission <- synthetic_ros_submission(root)
  online <- ros.form.model::load_ros_catalogues(list(submission$plan$model), submission$configuration)
  unlink(c(submission$configuration, file.path(root, c("code-lists", "registries",
    "code-lists-cache", "registries-cache"))), recursive = TRUE)
  offline <- readRDS(file.path(root, "catalogues.rds"))
  key <- "code_lists/refs_admin.countries/code"
  expect_identical(attr(online, "provenance")[[key]]$sha256,
    attr(offline, "provenance")[[key]]$sha256)
  validate <- function(catalogues, directory) validate_ros_workbook(submission$workbook,
    file.path(root, directory), submission$plan, catalogues, log = function(...) NULL)
  expect_equal(validate(online, "online")$findings, validate(offline, "offline")$findings)
  offline[[key]]$lookup$ignore_case <- !offline[[key]]$lookup$ignore_case
  expect_error(validate(offline, "different"), "Catalogue lookup settings differ", fixed = TRUE)
})

test_that("a batch rejects a catalogue RDS missing a lookup for its second model", {
  root <- withr::local_tempdir()
  submission <- synthetic_ros_submission(root, from_rds = FALSE)
  path <- file.path(root, "catalogues.rds")
  form.model::write_catalogues(submission$catalogues, path)
  saved <- readRDS(path)
  plan <- create_ros_validation_batch_plan(submission$input, saved,
    output_directory = root, batch_name = "covered")
  expect_identical(plan$jobs$gear, "ps")

  second <- load_ros_validation_plan("ll", submission$version)
  required <- names(attr(second$model, "reference_lookups", exact = TRUE))
  missing <- setdiff(required, names(saved))
  expect_gt(length(missing), 0L)
  folder <- file.path(submission$input, "2025", "MUS", "LL", paste0("v", submission$version))
  dir.create(folder, recursive = TRUE)
  file.create(file.path(folder, "second.xlsx"))
  expect_error(create_ros_validation_batch_plan(submission$input, saved,
    output_directory = root, batch_name = "both"),
    paste0("Missing catalogue lookup: ", missing[1L]), fixed = TRUE)
  expect_false(dir.exists(file.path(root, "both")))
})

test_that("an offline ROS publication links to its own summary and evidence", {
  root <- withr::local_tempdir()
  submission <- synthetic_ros_submission(root)
  batch <- create_ros_validation_batch_plan(submission$input, submission$catalogues,
    output_directory = root, batch_name = "offline")
  validate_ros_batch(batch)
  output <- capture.output({
    reports <- write_ros_batch_reports(batch, standalone = TRUE)
    publication <- prepare_ros_batch_publication(batch, standalone = TRUE)
  }, type = "message")
  expect_identical(grep("READY", output, value = TRUE), "  VALIDATION BATCH REPORT READY")
  expect_match(grep("file:///", output, value = TRUE), "/publication/index[.]html$")
  expect_true(all(endsWith(list.files(reports, recursive = TRUE), ".html")))
  pages <- list.files(publication, recursive = TRUE)
  expect_true(all(endsWith(pages, ".html")))
  expect_true("reference-code_lists-evidence/index.html" %in% pages)
  index <- readLines(file.path(publication, "index.html"))
  expect_false(any(grepl('href="../"', index, fixed = TRUE)))
  for (page in pages) {
    html <- readLines(file.path(publication, page))
    expect_false(any(grepl("report-assets/", html, fixed = TRUE)))
    expect_true(any(grepl("data:text/csv;base64,", html, fixed = TRUE)))
  }

  expect_no_message(path <- write_ros_batch_publication_zip(batch, file.path(root, "batch.zip")),
    message = "REPORT READY")
  expect_setequal(utils::unzip(path, list = TRUE)$Name, paste0("publication/", pages))
  utils::unzip(path, exdir = file.path(root, "extracted"))
  html <- readLines(file.path(root, "extracted", "publication", "index.html"))
  expect_true(any(grepl("<title>ROS validation summary", html, fixed = TRUE)))
  expect_false(any(grepl('href="../"', html, fixed = TRUE)))
  expect_identical(readLines(file.path(publication, "index.html")), index)
})
