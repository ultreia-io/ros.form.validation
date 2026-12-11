#' Plan a complete ROS validation batch
#'
#' Scan the classified input tree once and freeze its work list, form definitions,
#' rules and prepared catalogue lookups. Planning does not open input workbooks.
#' @param input Classified input root.
#' @param versions Optional supported form versions. Omit to include every version found.
#' @param output Full path to a new timestamped batch directory. For existing
#'   calls. Use `output_directory` and `batch_name` in new calls.
#' @param output_directory Parent directory for the batch. Defaults to `output`.
#' @param batch_name Name of the new batch directory. Defaults to
#'   `ros-validation-<UTC timestamp>`. Use letters, digits, underscores and
#'   hyphens, starting with a letter or digit.
#' @inheritParams validate_ros_workbook
#' @inheritParams find_ros_workbooks
#' @inheritParams load_ros_validation_plan
#' @return A neutral `validation_batch_plan`, also saved as `plan.rds`.
#' @details `plan.json` contains portable relative paths and grouping metadata for
#'   future report navigation. Private paths and frozen resources stay in local RDS
#'   files. Jobs follow the gear/version pairs in the selected workbook paths.
#'   Input hashes bind validation to the planned files. Use a new plan after changing
#'   inputs or validation resources. Later stages never discover additional inputs.
#'   Each resource bundle stores the supplied catalogue lookups needed by its forms.
#' @export
create_ros_validation_batch_plan <- function(input, catalogues, versions = NULL, output = NULL,
                                country = NULL, year = NULL, gear = NULL, meta_as_warnings = TRUE, trim_ws = TRUE,
                                output_directory = "output", batch_name = NULL) {
  # Configure the callback now; the batch invokes it only during validation.
  reader <- ros_workbook_reader_supplier(trim_ws)
  check_meta_as_warnings(meta_as_warnings)
  input <- normalizePath(input, mustWork = TRUE)
  files <- scan_ros_inputs(input, versions, country, year, gear)
  jobs <- unique(data.frame(model_version = files$model_version, gear = tolower(files$gear)))
  if (nrow(jobs)) {
    versions <- unique(jobs$model_version)
  } else if (!is.null(versions) && !is.null(gear)) {
    jobs <- expand.grid(model_version = unique(versions), gear = unique(gear), stringsAsFactors = FALSE)
    versions <- unique(versions)
  }
  if (!nrow(jobs) && is.null(versions)) stop("No workbooks match the batch filters", call. = FALSE)
  form.model::require_unique_named_list(catalogues, "catalogues")
  if (is.null(output)) {
    form.model::require_nonempty_string(output_directory, "output_directory")
    if (is.null(batch_name)) {
      batch_name <- paste0("ros-validation-", format(Sys.time(), "%Y-%m-%dT%H%M%SZ", tz = "UTC"))
    } else {
      form.model::require_nonempty_string(batch_name, "batch_name")
      if (!grepl("^[A-Za-z0-9][A-Za-z0-9_-]*$", batch_name) ||
          grepl("^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])$", batch_name, ignore.case = TRUE))
        stop("batch_name must be a portable directory name starting with a letter or digit", call. = FALSE)
    }
    output <- file.path(output_directory, batch_name)
  } else {
    if (!missing(output_directory) || !is.null(batch_name))
      stop("Supply output or output_directory and batch_name separately", call. = FALSE)
    form.model::require_nonempty_string(output, "output")
    if (!grepl("^ros-validation-[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{6}Z$", basename(output)))
      stop("Batch directory must be named ros-validation-<UTC timestamp>", call. = FALSE)
  }
  if (file.exists(output)) stop("Batch directory already exists: ", output, call. = FALSE)
  dir.create(dirname(output), recursive = TRUE, showWarnings = FALSE)
  output <- file.path(normalizePath(dirname(output), mustWork = TRUE), basename(output))
  if (startsWith(paste0(output, "/"), paste0(input, "/")))
    stop("Batch output must be outside the input tree", call. = FALSE)
  if (!nrow(jobs)) stop("No workbooks match the batch filters", call. = FALSE)
  plans_by_version <- stats::setNames(lapply(versions, function(version) {
    gears <- jobs$gear[jobs$model_version == version]
    rules_plans <- stats::setNames(lapply(gears, load_ros_validation_plan, version = version,
      meta_as_warnings = meta_as_warnings), gears)
    rules_plans <- lapply(rules_plans, function(rules_plan) {
      rules_plan$metadata$options$trim_ws <- trim_ws
      rules_plan$metadata$options$missing_values <- ros_missing_value_policy()
      rules_plan
    })
    rules_plans
  }), versions)
  resources <- lapply(plans_by_version, function(plans) {
    lookups <- if (nrow(files)) catalogues_for_plans(catalogues, unname(plans)) else list()
    list(plans = plans, references = lookups)
  })
  jobs$id <- paste(jobs$model_version, jobs$gear, sep = "-")
  jobs$resource <- jobs$model_version
  jobs$plan <- jobs$gear
  files$job <- paste(files$model_version, tolower(files$gear), sep = "-", recycle0 = TRUE)
  files$title <- paste("ROS validation report -", tolower(files$gear), "-", files$relative, recycle0 = TRUE)
  form.validation::write_validation_batch_plan(files, jobs, resources, output,
    group_columns = c("year", "country", "gear", "version"), identity_columns = c("gear", "version"),
    model_versions = versions, packages = c("ros.form.validation", "ros.form.model"),
    metadata = list(consumer = "ros.form.validation", input = input,
      options = list(meta_as_warnings = meta_as_warnings, trim_ws = trim_ws, missing_values = ros_missing_value_policy()),
      filters = list(country = unique(files$country), year = unique(files$year),
        gear = unique(tolower(files$gear)), versions = unique(files$model_version))),
    config = list(blank_strings = TRUE), reader = reader, prepare_data = ros_preparation_supplier(unlist(lapply(resources, function(bundle) bundle$plans), recursive = FALSE)))
}

#' Read a saved ROS batch plan
#' @param plan A `validation_batch_plan`, its batch directory, or its local `plan.rds` file.
#' @return The verified plan, with its current local batch directory.
#' @details RDS files are local application artifacts; read only plans you trust.
#'   Reading a plan does not scan inputs or reopen reference CSV files.
#' @export
read_ros_validation_batch_plan <- function(plan) {
  batch_plan <- form.validation::read_validation_batch_plan(plan)
  if (!identical(batch_plan$metadata$consumer, "ros.form.validation")) stop("Expected a ROS batch plan", call. = FALSE)
  batch_plan
}
