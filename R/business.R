#' Warn when a field value fails a pattern
#'
#' Declare a regular expression under `<sheet_name>/<field_name>/pattern_warning`
#' in the content stage. The ROS plan binds this callback as a warning.
#'
#' @param inputs Unused.
#' @param context `field_values` supplies the target field's values and locations.
#' @param parameters `field` names the target and `value` is the regular expression.
#' @return One finding per supplied value that fails the pattern, or `NULL`.
#' @keywords internal
rule_content_pattern_warning <- function(inputs, context, parameters) {
  field <- context$field_values(parameters$field)
  rows <- field$eligible[!grepl(parameters$value, field$values, perl = TRUE)]
  if (!length(rows)) return(NULL)
  form.validation::create_validation_findings("Value does not match pattern",
    row = field$rows[rows], sheet = field$sheet, field = field$field,
    column = field$column, value = field$original[rows], expected = list(parameters$value))
}
