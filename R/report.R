#' Write one ROS input's validation report
#'
#' Use the shared report renderer with the matching ROS form and report title.
#' For standalone reports, R prints the local file URL after writing the pages.
#' The existing validation result is reused; no workbook is read or revalidated.
#' @param result A result from [validate_ros_workbook()] or [validate_ros_data()].
#' @param path Destination HTML filename.
#' @param overwrite Replace an existing report? Defaults to `FALSE`.
#' @param parent_report Optional URL of the parent aggregate report.
#' @param standalone Embed data and assets in each page for offline use?
#'   Keep all HTML pages together in a separate directory for each workbook.
#' @return The normalized HTML path, invisibly.
#' @examples
#' if (interactive()) {
#'   result <- validate_ros_data(
#'     name = ros.form.model::ROS_GEAR_LL, data = list(), source = "submission.xlsx",
#'     version = ros.form.model::ROS_FORM_VERSION_4_1_0
#'   )
#'   write_ros_validation_report(result, tempfile(fileext = ".html"))
#' }
#' @importFrom servr httd
#' @export
write_ros_validation_report <- function(result, path, overwrite = FALSE, parent_report = NULL,
                                        standalone = TRUE) {
  report <- prepare_ros_report(result)
  name <- result$model$form$id
  title <- if (isTRUE(standalone)) {
    ros_report_title(result)
  } else {
    paste("ROS validation report \u2014", name)
  }
  written <- form.validation::write_validation_report(report, path,
    title = title,
    overwrite = overwrite, parent_report = parent_report, standalone = standalone,
    stylesheet = system.file("report", "iotc.css", package = "ros.form.validation", mustWork = TRUE),
    logo = system.file("report", "IOTC_with_text.png", package = "ros.form.validation", mustWork = TRUE))
  if (standalone) show_report_url(written)
  invisible(written)
}

# Encode literal filename characters, preserving path separators and drive letters.
report_file_url <- function(path) {
  encoded <- utils::URLencode(enc2utf8(path), reserved = TRUE, repeated = TRUE)
  encoded <- gsub("%2F", "/", encoded, fixed = TRUE)
  if (startsWith(encoded, "//")) return(paste0("file:", encoded))
  encoded <- sub("^([A-Za-z])%3A/", "/\\1:/", encoded)
  paste0("file://", encoded)
}

show_report_url <- function(path, batch = FALSE, log = message) {
  url <- report_file_url(normalizePath(path, winslash = "/", mustWork = TRUE))
  heading <- if (batch) "VALIDATION BATCH REPORT READY" else "VALIDATION REPORT READY"
  border <- strrep("=", 64L)
  log(paste0("\n", border, "\n  ", heading, "\n\n  ", url,
    "\n\n  Copy this URL into your browser to open the report.\n", border, "\n"))
}

#' Preview saved ROS validation reports
#'
#' Open the directory's `index.html` through a local HTTP server so the browser
#' can load the reports and their supporting files.
#' @param directory Directory containing a workbook report or a batch publication.
#' @return A server handle, invisibly. Use `url` to open the report and
#'   `stop_server()` to stop the preview.
#' @seealso [validate_ros_workbook()], [prepare_ros_batch_publication()]
#' @examples
#' \dontrun{
#' validation_preview <- preview_ros_validation_report(directory = "report")
#' validation_preview$stop_server()
#' }
#' @export
preview_ros_validation_report <- function(directory) {
  form.model::require_nonempty_string(directory, "directory")
  form.validation::preview_validation_report(path = file.path(directory, "index.html"))
}

prepare_ros_report <- function(result) {
  if (!inherits(result, "validation_result")) stop("result must come from validate_ros_data()", call. = FALSE)
  name <- result$model$form$id
  model <- ros.form.model::load_ros_form_model(name, result$model$form$version)
  form.validation::prepare_validation_report_data(result, model,
    context = list(gear = name))
}

ros_report_title <- function(result) {
  paste("ROS validation report -", result$model$form$id, result$model$form$version, "-", result$source)
}

#' Save one ROS validation report as a ZIP file
#'
#' Reuse the result without reading or validating the workbook again.
#' Extract the entire ZIP and open `report/index.html` in a browser.
#' @inheritParams write_ros_validation_report
#' @param path Destination ZIP filename.
#' @param overwrite Replace an existing ZIP file? Defaults to `FALSE`.
#' @return The normalized ZIP path, invisibly.
#' @export
write_ros_validation_report_zip <- function(result, path, overwrite = FALSE) {
  report <- prepare_ros_report(result)
  form.validation::write_validation_report_zip(report, path, overwrite = overwrite,
    title = ros_report_title(result),
    stylesheet = system.file("report", "iotc.css", package = "ros.form.validation", mustWork = TRUE),
    logo = system.file("report", "IOTC_with_text.png", package = "ros.form.validation", mustWork = TRUE))
}
