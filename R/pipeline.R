#' Validate every input in a saved ROS batch plan
#' @inheritParams read_ros_validation_batch_plan
#' @inheritParams form.validation::validate_batch
#' @param workers Maximum forms to validate concurrently; defaults to one.
#' @return Validation stage state, invisibly.
#' @details Delegates execution, checkpointing, timings and resume to
#'   [form.validation::validate_batch()]. Generates no CSV or HTML reports.
#' @export
validate_ros_batch <- function(plan, resume = TRUE, workers = 1L) {
  batch_plan <- read_ros_validation_batch_plan(plan)
  form.validation::validate_batch(batch_plan, resume = resume, workers = workers)
}

#' Generate individual ROS reports from saved results
#' @inheritParams read_ros_validation_batch_plan
#' @inheritParams validate_ros_workbook
#' @param standalone Embed all data in each workbook's HTML pages in `reports/`?
#'   Defaults to FALSE. Select the publication format independently.
#' @param overwrite Rebuild the complete reports directory from saved results.
#' @param workers Maximum forms to render concurrently; defaults to one.
#' @return The reports directory, invisibly.
#' @details Delegates saved-result rendering and staging to the neutral engine,
#'   with IOTC branding. Reads no input form or reference CSV.
#' @export
write_ros_batch_reports <- function(plan, report_filename = "index.html", overwrite = FALSE, workers = 1L, standalone = FALSE) {
  batch_plan <- read_ros_validation_batch_plan(plan)
  form.validation::write_validation_batch_reports(batch_plan,
    report_filename = report_filename, overwrite = overwrite, workers = workers, standalone = standalone,
    reference_context_columns = setdiff(unique(c(batch_plan$group_columns, batch_plan$identity_columns)), "version"),
    stylesheet = system.file("report", "iotc.css", package = "ros.form.validation", mustWork = TRUE),
    logo = system.file("report", "IOTC_with_text.png", package = "ros.form.validation", mustWork = TRUE))
}

#' Build aggregate reports and a clean ROS publication
#' @inheritParams read_ros_validation_batch_plan
#' @param output New publication directory. Defaults to `publication` inside the batch.
#' @param report_filename HTML filename used by the individual and aggregate reports.
#' @param standalone Write the full publication as linked offline HTML pages?
#'   Defaults to FALSE for HTTP serving, independently of the individual reports.
#'   When TRUE, R prints the local URL of the batch summary.
#' @param comment Optional plain-text note shown in the batch catalog.
#' @param workers Maximum top-level aggregate directories to build concurrently; defaults to one.
#' @return The prepared publication directory, invisibly.
#' @details Delegates artifact copying, aggregates, navigation, evidence and
#'   verification to the neutral engine. Keeps the publication manifest and portable
#'   plan beside the served directory. Raw results and local paths are excluded. No upload is performed.
#'   The Warning findings card explains the META option saved in the batch plan.
#' @export
prepare_ros_batch_publication <- function(plan, output = NULL, report_filename = "index.html", comment = NULL, workers = 1L, standalone = FALSE) {
  publication <- build_ros_batch_publication(plan, output, report_filename, comment, workers, standalone)
  if (standalone) show_report_url(file.path(publication, report_filename), batch = TRUE)
  invisible(publication)
}

# ZIP creation uses a temporary publication that must never be advertised.
build_ros_batch_publication <- function(plan, output, report_filename, comment = NULL, workers = 1L, standalone) {
  batch_plan <- read_ros_validation_batch_plan(plan)
  publication <- form.validation::prepare_validation_batch_publication(batch_plan,
    output = output, report_filename = report_filename, title = "ROS validation reports",
    stylesheet = system.file("report", "iotc.css", package = "ros.form.validation", mustWork = TRUE),
    logo = system.file("report", "IOTC_with_text.png", package = "ros.form.validation", mustWork = TRUE),
    reference_context_columns = "gear",
    report_notes = ros_meta_report_note(batch_plan$metadata$options$meta_as_warnings),
    comment = comment, workers = workers, standalone = standalone)
  finish_ros_publication_navigation(publication, standalone = standalone)
  invisible(publication)
}

#' Save a complete ROS batch publication as a ZIP file
#'
#' Run [write_ros_batch_reports()] first. The ZIP includes summaries at each
#' level, individual reports and evidence pages. Extract the entire ZIP and
#' open `publication/index.html` in a browser. No server is needed.
#' @inheritParams prepare_ros_batch_publication
#' @inheritParams write_ros_validation_report_zip
#' @return The normalized ZIP path, invisibly.
#' @export
write_ros_batch_publication_zip <- function(plan, path, overwrite = FALSE, workers = 1L) {
  form.validation::write_validation_batch_publication_zip(plan, path,
    overwrite = overwrite, workers = workers, prepare = build_ros_batch_publication)
}
