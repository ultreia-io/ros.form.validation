#' Load versioned ROS validation rules
#'
#' Load the generated file followed by the packaged business file when present.
#' Additional business files use explicitly supplied R callbacks; no file is
#' sourced and no YAML expression is evaluated.
#' The built-in `pattern_warning` callback reports mismatches as warnings.
#' @param name Workbook model: `ros.form.model::ROS_GEAR_LL` (longline) or
#'   `ros.form.model::ROS_GEAR_PS` (purse seine).
#' @param version Required exact model version; no default is selected.
#' @param business Optional character vector of additional business YAML paths.
#'   Files must bind to the same model and rules version as the installed rules.
#' @param checks Named list of additional callbacks with signature
#'   `function(inputs, context, parameters)`. Use `rule_<stage>_<control>`,
#'   where the last component of the business rule ID gives the control name.
#' @param meta_as_warnings Report META content errors as warnings? Defaults to
#'   `TRUE`. Structure checks and execution statuses are unchanged. Set `FALSE`
#'   to retain the original META severities. The choice is saved with the result.
#' @return A `validation_plan` for `form.validation::validate_data()`.
#' @seealso [form.validation documentation](https://ultreia-io.github.io/form.validation/)
#' @examples
#' plan <- load_ros_validation_plan(
#'   name = ros.form.model::ROS_GEAR_LL, version = ros.form.model::ROS_FORM_VERSION_4_1_0
#' )
#' plan$rules_version
#' @export
load_ros_validation_plan <- function(name, version,
                           business = NULL, checks = list(), meta_as_warnings = TRUE) {
  check_meta_as_warnings(meta_as_warnings)
  model <- ros.form.model::load_ros_form_model(name, version)
  model <- ros.form.model::resolve_ros_lookups(model)
  directory <- system.file("rules", version, package = "ros.form.validation", mustWork = TRUE)
  builtin <- list(rule_content_pattern_warning = rule_content_pattern_warning)
  form.model::require_unique_named_list(checks, "checks")
  if (any(names(checks) %in% names(builtin))) stop("Built-in ROS callbacks cannot be replaced", call. = FALSE)
  plan <- form.validation::load_named_validation_plan(name, directory, model = model,
    checks = c(builtin, checks), business = if (is.null(business)) character() else business)
  plan$rules <- lapply(plan$rules, function(rule) {
    if (identical(rule$check, rule_content_pattern_warning)) rule$severity <- "warning"
    if (meta_as_warnings && rule$stage != "structure" && rule$severity == "error") {
      sheets <- c(rule$sheet, rule$parameters$sheet)
      fields <- c(rule$field, rule$parameters$field)
      if ("META" %in% sheets || any(startsWith(as.character(fields), "META.")))
        rule$severity <- "warning"
    }
    rule
  })
  plan$metadata <- list(options = list(meta_as_warnings = meta_as_warnings),
    report_notes = ros_meta_report_note(meta_as_warnings))
  plan
}

#' Describe the recorded META policy for individual and aggregate reports
#' @param meta_as_warnings Saved logical option, or NULL for batches without it.
#' @return Policy text, or an empty character vector when the policy is unknown.
#' @keywords internal
ros_meta_report_note <- function(meta_as_warnings) {
  if (is.null(meta_as_warnings)) return(character())
  check_meta_as_warnings(meta_as_warnings)
  if (meta_as_warnings) "META content issues are reported as warnings." else
    "META content checks use their original rule severities."
}

#' Check the META content severity option
#' @param meta_as_warnings Scalar logical policy.
#' @return Nothing; invalid values raise an error.
#' @keywords internal
check_meta_as_warnings <- function(meta_as_warnings) {
  if (!is.logical(meta_as_warnings) || length(meta_as_warnings) != 1L || is.na(meta_as_warnings))
    stop("meta_as_warnings must be TRUE or FALSE", call. = FALSE)
}

#' Validate supplied ROS data
#'
#' Run the versioned ROS checks with explicit data and prepared catalogues.
#' @inheritParams load_ros_validation_plan
#' @param data Named list of data frames or matrices in model sheet order.
#'   Retain physical preamble rows; columns follow the model field order.
#'   Nothing is coerced or loaded.
#' @inheritParams validate_ros_workbook
#' @details
#'   Catalogue-owned aliases are applied automatically. Matching and case
#'   policies come from the rules; each value must match exactly one row.
#'   All catalogue records are supplied explicitly; no external service is queried.
#' @param source Input label retained in findings and result exports.
#' @param config Options for `form.validation::validate_data()`. The default
#'   treats empty strings as missing, matching the workbook rules. Whitespace
#'   and `"-"` remain literal values; any import normalization is caller-owned.
#' @return The unchanged `validation_result` from form.validation, including
#'   findings and execution status. Export with
#'   `form.validation::write_validation_results_csv()` for `summary.csv` and
#'   `findings.csv` in one directory per input. Use [`write_ros_validation_report()`][ros.form.validation::write_ros_validation_report]
#'   to render the same result as a standalone HTML report.
#' @details All structure checks run first. Structural errors or unfinished
#'   structure checks skip every generated and business check. After structure
#'   passes, generated checks run before business checks in one content ruleset.
#'   Structural warning and info findings do not close the gate.
#'   Missing lookups make affected rules incomplete. Invalid
#'   indexes make execution fail. Unknown keys are validation findings.
#'   Unresolved source declarations are reported as incomplete execution when
#'   their affected sheet is supplied.
#' @seealso [form.validation documentation](https://ultreia-io.github.io/form.validation/)
#' @examples
#' result <- validate_ros_data(
#'   name = ros.form.model::ROS_GEAR_LL, data = list(), source = "empty.xlsx",
#'   version = ros.form.model::ROS_FORM_VERSION_3_3_0
#' )
#' result$status
#' @export
validate_ros_data <- function(name, data, catalogues = list(), source = "<data>",
                         version,
                         config = list(blank_strings = TRUE),
                         business = NULL, checks = list(), meta_as_warnings = TRUE) {
  plan <- load_ros_validation_plan(name, version, business, checks, meta_as_warnings = meta_as_warnings)
  form.validation::validate_data(plan, data, catalogues, source, config)
}
