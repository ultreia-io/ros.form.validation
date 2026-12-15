test_that("validation of supplied data can render a standalone report", {
  directory <- withr::local_tempdir()
  result <- validate_ros_data("ll", data = list(), version = "4.2.0", source = "empty-submission.xlsx")
  report <- file.path(directory, "report.html")

  expect_s3_class(result, "validation_result")
  expect_identical(result$source, "empty-submission.xlsx")
  expect_true("META/sheet_present" %in% result$findings$rule_id)
  expect_identical(normalizePath(write_ros_validation_report(result, report), winslash = "/"),
    normalizePath(report, winslash = "/"))
  expect_true(any(grepl("ROS validation report", readLines(report, warn = FALSE), fixed = TRUE)))
  expect_error(write_ros_validation_report(list(), report), "result must come from validate_ros_data()", fixed = TRUE)
})

test_that("plans reject invalid META policies and business paths", {
  expect_error(load_ros_validation_plan("ps", "4.2.0", meta_as_warnings = NA),
    "meta_as_warnings must be TRUE or FALSE", fixed = TRUE)
  expect_error(load_ros_validation_plan("ps", "4.2.0", business = ""),
    "business must contain explicit YAML filenames", fixed = TRUE)
})

test_that("ROS trip format failures warn and missing trip identifiers remain errors", {
  for (version in ros.form.model::ROS_AVAILABLE_FORM_VERSIONS) {
    legacy <- version == "3.3.0"
    field_name <- if (legacy) "observed_trip_number" else "observed_trip_id"
    for (gear in ros.form.model::ROS_AVAILABLE_GEARS) {
      generated <- system.file("rules", version, paste0(gear, "-generated-validation.yaml"),
        package = "ros.form.validation", mustWork = TRUE)
      generated_rules <- yaml::read_yaml(generated)$stages$content
      rule <- generated_rules[["O-INFO/observed_trip_id/pattern"]]
      expect_identical(rule$severity, if (legacy) NULL else "warning")
      business <- system.file("rules", version, paste0(gear, "-business-validation.yaml"),
        package = "ros.form.validation", mustWork = TRUE)
      expect_null(yaml::read_yaml(business)$stages$content[["O-INFO/observed_trip_id/pattern"]])

      plan <- load_ros_validation_plan(gear, version, meta_as_warnings = FALSE)
      model <- plan$model
      if (!legacy) {
        field <- form.model::get_form_field(model, "O-INFO.observed_trip_id")
        expect_identical(rule$value, field$pattern$value)
      }
      sheets <- form.model::get_form_sheets(model)
      data <- lapply(sheets, function(sheet) {
        layout <- sheet$layout
        rows <- if (layout$kind == "cells") layout$row_count else layout$start_row - 1L
        matrix(NA_character_, nrow = rows, ncol = layout$column_count)
      })
      other_gear <- if (gear == "ll") "ps" else "ll"
      finalized <- if (legacy) "TRIP-42" else paste0("2024-01-01/OBSERVER/VESSEL/", toupper(gear))
      provisional <- paste0("fr.ird.data.", gear, ".common.Trip#1737547018285#0.9924614802638705")
      invalid <- sub("#0[.].*$", "#invalid", provisional)
      wrong_gear <- paste0("fr.ird.data.", other_gear, ".common.Trip#1737547018285#0.992")
      identifiers <- c(finalized, provisional, invalid, wrong_gear, NA_character_)
      observation_rows <- matrix(NA_character_, nrow = length(identifiers),
        ncol = ncol(data[["O-INFO"]]))
      observation_rows[, match(field_name, names(sheets[["O-INFO"]]$fields))] <- identifiers
      data[["O-INFO"]] <- rbind(data[["O-INFO"]], observation_rows)

      result <- form.validation::validate_data(plan, data)
      expect_true(result$structure_passed)
      prefix <- paste0("O-INFO/", field_name, "/")
      trip_findings <- result$findings[startsWith(result$findings$rule_id, prefix), ]
      trip_findings <- trip_findings[order(trip_findings$row), ]
      expect_identical(trip_findings$row,
        sheets[["O-INFO"]]$layout$start_row + if (legacy) 4L else 1:4)
      expect_identical(trip_findings$severity,
        if (legacy) "error" else c("warning", "warning", "warning", "error"))
      expect_identical(trip_findings$rule_id,
        paste0(prefix, if (legacy) "mandatory" else c(rep("pattern", 3L), "mandatory")))
    }
  }
})

test_that("standalone workbook and saved-result reports retain offline evidence links", {
  root <- withr::local_tempdir()
  submission <- synthetic_ros_submission(root)
  output <- capture.output({
    result <- validate_ros_workbook(submission$workbook, file.path(root, "direct"),
      submission$plan, submission$catalogues, report_filename = "review.html")
  }, type = "message")
  expect_identical(grep("READY", output, value = TRUE), "  VALIDATION REPORT READY")
  expect_match(grep("file:///", output, value = TRUE), "/direct/review[.]html$")
  expect_message(write_ros_validation_report(result, file.path(root, "saved", "review.html")),
    "file:///[^\n]+/saved/review[.]html")
  for (folder in file.path(root, c("direct", "saved"))) {
    pages <- list.files(folder, recursive = TRUE)
    expect_true(all(endsWith(pages, "review.html")))
    evidence <- "reference-code_lists-evidence/review.html"
    expect_true(evidence %in% pages)
    main <- readLines(file.path(folder, "review.html"))
    expect_true(any(grepl(result$model$form$version, main, fixed = TRUE)))
    expect_true(any(grepl(basename(result$source), main, fixed = TRUE)))
    expect_true(any(grepl(evidence, main, fixed = TRUE)))
    expect_true(any(grepl("data:image/png;base64,", main, fixed = TRUE)))
    detail <- readLines(file.path(folder, evidence))
    expect_true(any(grepl('href="../review.html"', detail, fixed = TRUE)))
    expect_true(any(grepl('download="values.csv"', detail, fixed = TRUE)))
    expect_false(any(grepl("report-assets/", detail, fixed = TRUE)))
  }

  path <- write_ros_validation_report_zip(result, file.path(root, "report.zip"))
  pages <- utils::unzip(path, list = TRUE)$Name
  expect_true("report/reference-code_lists-evidence/index.html" %in% pages)
  utils::unzip(path, exdir = root)
  html <- readLines(file.path(root, "report", "index.html"))
  expect_true(any(grepl("data:image/png;base64,", html, fixed = TRUE)))
  expect_true(any(grepl(result$model$form$version, html, fixed = TRUE)))
})

test_that("file URLs preserve drive letters and encode literal path characters", {
  expect_identical(report_file_url("C:/ROS test/100% #1/index.html"),
    "file:///C:/ROS%20test/100%25%20%231/index.html")
  expect_identical(report_file_url("/tmp/caf\u00e9/%20.html"),
    "file:///tmp/caf%C3%A9/%2520.html")
  expect_identical(report_file_url("//server/share/report 1.html"),
    "file://server/share/report%201.html")
})
