#' Write one ROS input's validation report
#'
#' Use the shared report renderer with the matching ROS form and report title.
#' The existing validation result is reused; no workbook is read or revalidated.
#' @param result A result from [`validate_ros_data()`][ros.form.validation::validate_ros_data].
#' @param path Destination HTML filename.
#' @param overwrite Replace an existing report? Defaults to `FALSE`.
#' @param parent_report Optional URL of the parent aggregate report.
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
write_ros_validation_report <- function(result, path, overwrite = FALSE, parent_report = NULL) {
  if (!inherits(result, "validation_result")) stop("result must come from validate_ros_data()", call. = FALSE)
  name <- result$model$form$id
  model <- ros.form.model::load_ros_form_model(name, result$model$form$version)
  report <- form.validation::prepare_validation_report_data(result, model,
    context = list(gear = name))
  form.validation::write_validation_report(report, path,
    title = paste("ROS validation report \u2014", name),
    overwrite = overwrite, parent_report = parent_report,
    stylesheet = system.file("report", "iotc.css", package = "ros.form.validation", mustWork = TRUE),
    logo = system.file("report", "IOTC_with_text.png", package = "ros.form.validation", mustWork = TRUE))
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
