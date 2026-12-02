test_that("validation of supplied data can render a standalone report", {
  directory <- withr::local_tempdir()
  result <- validate_ros_data("ll", data = list(), version = "4.2.0", source = "empty-submission.xlsx")
  report <- file.path(directory, "report.html")

  expect_s3_class(result, "validation_result")
  expect_identical(result$source, "empty-submission.xlsx")
  expect_true("sheet/META/presence" %in% result$findings$rule_id)
  expect_identical(normalizePath(write_ros_validation_report(result, report), winslash = "/"),
    normalizePath(report, winslash = "/"))
  expect_true(any(grepl("ROS validation report", readLines(report, warn = FALSE), fixed = TRUE)))
  expect_error(write_ros_validation_report(list(), report), "result must come from validate_ros_data()", fixed = TRUE)
})

test_that("plans reject invalid META policies and replacement of built-in callbacks", {
  expect_error(load_ros_validation_plan("ps", "4.2.0", meta_as_warnings = NA),
    "meta_as_warnings must be TRUE or FALSE", fixed = TRUE)
  expect_error(load_ros_validation_plan("ps", "4.2.0", checks = list(registry_match = identity)),
    "Built-in ROS callbacks cannot be replaced", fixed = TRUE)
  expect_error(load_ros_validation_plan("ps", "4.2.0", business = ""),
    "business must contain explicit YAML filenames", fixed = TRUE)
})
