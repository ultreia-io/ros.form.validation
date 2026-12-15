write_completed_version_run <- function(directory, count, report_filename = NULL) {
  dir.create(directory, recursive = TRUE, showWarnings = FALSE)
  yaml::write_yaml(list(selected_files = count, report_filename = report_filename),
    file.path(directory, "run.yaml"))
  writeLines(sprintf("2024-01-02T00:00:00Z FINISHED %d inputs; 0 export failures;", count),
    file.path(directory, "run.log"))
}

test_that("version runs publish reports, empty versions and verified checksums", {
  root <- withr::local_tempdir()
  submission <- synthetic_ros_submission(root)
  batch <- file.path(root, "ros-validation-2024-01-02T000000Z")
  run <- file.path(batch, paste0("v", submission$version, "_country-all"))
  write_completed_version_run(run, 1L, "form-report.html")
  write_completed_version_run(file.path(batch, "v4.1.0_country-all"), 0L)
  relative <- paste("2024/EU-FRANCE/PS", paste0("v", submission$version), "synthetic.xlsx", sep = "/")
  leaf <- file.path(run, relative)
  validate_ros_workbook(submission$workbook, leaf, submission$plan,
    catalogues = submission$catalogues, report_filename = "form-report.html", standalone = FALSE,
    log = function(...) NULL)

  raw_report <- file.path(leaf, "form-report.html")
  before <- form.model::compute_file_sha256(raw_report)
  publication <- prepare_ros_publication_from_version_runs(batch, report_filename = "overview.html",
    comment = "Synthetic publication")
  manifest_path <- paste0(publication, ".json")
  manifests <- jsonlite::read_json(manifest_path, simplifyVector = TRUE)
  expect_identical(manifests$individual_reports, 1L)
  expect_identical(manifests$no_inputs, "v4.1.0")
  expect_identical(manifests$comment, "Synthetic publication")
  expect_identical(form.model::compute_file_sha256(raw_report), before)
  expect_false(file.exists(file.path(publication, relative, "evidence.json")))
  expect_true(file.exists(file.path(publication, "logs", paste0("v", submission$version, ".log"))))
  leaf_html <- readLines(file.path(publication, relative, "form-report.html"), warn = FALSE)
  expect_true(any(grepl("../../../../../overview.html", leaf_html, fixed = TRUE)))

  stamp <- as.POSIXct("2024-01-03 12:00:00", tz = "UTC")
  finish_ros_publication_navigation(publication, stamp)
  stamped <- jsonlite::read_json(manifest_path, simplifyVector = TRUE)
  expect_identical(stamped$published_at, "2024-01-03T12:00:00Z")
  aggregate <- file.path(publication, "overview.html")
  expect_true(any(grepl("2024/01/03 12:00 UTC", readLines(aggregate, warn = FALSE), fixed = TRUE)))
  expect_identical(stamped$files$sha256[stamped$files$path == "overview.html"],
    form.model::compute_file_sha256(aggregate))
})

test_that("version runs reject inconsistent metadata or repeated versions before publishing", {
  root <- withr::local_tempdir()
  batch <- file.path(root, "ros-validation-2024-01-02T000000Z")
  run <- file.path(batch, "v4.2.0_country-all")
  write_completed_version_run(run, 1L)
  output <- file.path(batch, "publication")
  expect_error(prepare_ros_publication_from_version_runs(batch),
    "Report count differs from run metadata", fixed = TRUE)
  expect_false(file.exists(output))

  writeLines("2024-01-02T00:00:00Z STARTED", file.path(run, "run.log"))
  expect_error(prepare_ros_publication_from_version_runs(batch), "Unfinished run:", fixed = TRUE)
  expect_false(file.exists(output))

  write_completed_version_run(run, 0L)
  write_completed_version_run(file.path(batch, "v4.2.0_country-MUS"), 0L)
  expect_error(prepare_ros_publication_from_version_runs(batch), "Duplicate model run", fixed = TRUE)
  expect_false(file.exists(output))
  expect_false(file.exists(paste0(output, ".json")))
})

test_that("publication rejects unexpected batch entries without leaving a temporary directory", {
  root <- withr::local_tempdir()
  batch <- file.path(root, "ros-validation-2024-01-02T000000Z")
  write_completed_version_run(file.path(batch, "v4.2.0_country-all"), 0L)
  writeLines("unexpected file", file.path(batch, "notes.txt"))

  expect_error(prepare_ros_publication_from_version_runs(batch), "Unexpected batch entries", fixed = TRUE)
  expect_identical(sort(list.files(batch, all.files = TRUE, no.. = TRUE)),
    c("notes.txt", "v4.2.0_country-all"))
})

test_that("publication rejects invalid run counts and reported export failures", {
  root <- withr::local_tempdir()
  batch <- file.path(root, "ros-validation-2024-01-02T000000Z")
  run <- file.path(batch, "v4.2.0_country-all")
  write_completed_version_run(run, -1L)
  expect_error(prepare_ros_publication_from_version_runs(batch), "Invalid selected_files", fixed = TRUE)

  write_completed_version_run(run, 1L)
  writeLines("2024-01-02T00:00:00Z FINISHED 1 inputs; 1 export failures;", file.path(run, "run.log"))
  expect_error(prepare_ros_publication_from_version_runs(batch), "Run has export failures:", fixed = TRUE)
  expect_identical(list.files(batch, all.files = TRUE, no.. = TRUE), basename(run))
})
