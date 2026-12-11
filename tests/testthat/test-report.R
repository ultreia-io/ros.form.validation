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

test_that("plans reject invalid META policies and replacement of built-in callbacks", {
  expect_error(load_ros_validation_plan("ps", "4.2.0", meta_as_warnings = NA),
    "meta_as_warnings must be TRUE or FALSE", fixed = TRUE)
  expect_error(load_ros_validation_plan("ps", "4.2.0", checks = list(rule_content_pattern_warning = identity)),
    "Built-in ROS callbacks cannot be replaced", fixed = TRUE)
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
      expect_null(generated_rules[["O-INFO/observed_trip_id/pattern"]])
      business <- system.file("rules", version, paste0(gear, "-business-validation.yaml"),
        package = "ros.form.validation", mustWork = TRUE)
      rule <- yaml::read_yaml(business)$stages$content[["O-INFO/observed_trip_id/pattern_warning"]]
      expect_identical(names(rule), if (legacy) NULL else "value")

      plan <- load_ros_validation_plan(gear, version, meta_as_warnings = FALSE)
      model <- plan$model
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
        paste0(prefix, if (legacy) "mandatory" else c(rep("pattern_warning", 3L), "mandatory")))
    }
  }
})
