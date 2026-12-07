#' Find classified ROS input workbooks
#' @param directory Root containing `<year>/<country>/<gear>/v<version>/*.xlsx`.
#' @param country,year Optional exact values; vectors select several values.
#' @param gear `"all"`, `ros.form.model::ROS_GEAR_LL`, `ros.form.model::ROS_GEAR_PS`, or both gear constants.
#' @param version Required exact form version; selects only its matching `v<version>` directory.
#' @return A data frame with path, relative path, gear, year, and country.
#' @details Filters intersect. Country filters are case-insensitive; gear filters
#'   use the lowercase form identifiers. Input directory names retain their case.
#'   Classification selects candidates; structure is checked against the chosen version.
#'   Filenames are preserved; Excel lock files and other version directories are excluded.
#' @export
find_ros_workbooks <- function(directory, country = NULL, year = NULL, gear = "all",
                                  version) {
  if (missing(version)) stop("Supply an explicit ROS data-model version", call. = FALSE)
  if (!is.character(version) || length(version) != 1L || is.na(version) ||
      !version %in% ros.form.model::ROS_AVAILABLE_FORM_VERSIONS) {
    stop("Unsupported ROS data-model version; available versions: ",
         paste(ros.form.model::ROS_AVAILABLE_FORM_VERSIONS, collapse = ", "), ".", call. = FALSE)
  }
  files <- scan_ros_inputs(directory, version, country, year, gear)
  files$gear <- tolower(files$gear)
  files[c("path", "relative", "gear", "year", "country")]
}

# One discovery pass for all requested versions; later stages consume its saved rows.
scan_ros_inputs <- function(directory, versions, country = NULL, year = NULL, gear = "all") {
  directory <- normalizePath(directory, mustWork = TRUE)
  gear <- ros_batch_gears(gear)
  paths <- sort(list.files(directory, pattern = "\\.xlsx$", recursive = TRUE, ignore.case = TRUE))
  parts <- strsplit(paths, "/", fixed = TRUE)
  keep <- vapply(parts, function(x) length(x) == 5L && tolower(x[[3]]) %in% gear &&
    grepl("^[0-9]{4}$", x[[1]]) && x[[4]] %in% paste0("v", versions) && !startsWith(x[[5]], "~$") &&
    (is.null(country) || toupper(x[[2]]) %in% toupper(country)) &&
    (is.null(year) || x[[1]] %in% as.character(year)), logical(1))
  parts <- parts[keep]; paths <- paths[keep]
  data.frame(path = file.path(directory, paths), relative = paths,
    gear = vapply(parts, `[[`, character(1), 3L), year = vapply(parts, `[[`, character(1), 1L),
    country = vapply(parts, `[[`, character(1), 2L),
    version = vapply(parts, `[[`, character(1), 4L),
    model_version = sub("^v", "", vapply(parts, `[[`, character(1), 4L)), stringsAsFactors = FALSE)
}

ros_batch_gears <- function(gear) {
  forms <- ros.form.model::ROS_AVAILABLE_GEARS
  if (identical(gear, "all")) return(forms)
  if (!is.character(gear) || !length(gear) || anyNA(gear) ||
      any(!gear %in% forms))
    stop("gear must be all or one or more of: ", paste(forms, collapse = ", "), call. = FALSE)
  unique(gear)
}

#' Prepare shared ROS references for validation
#' @param directory Folder containing code_lists and registries.
#' @param plans Selected validation plans.
#' @param prepare Prepare lookup caches for active jobs?
#' @return Shared snapshots with validation lookup caches when requested.
#' @export
read_ros_validation_snapshot <- function(directory, plans, prepare = TRUE) {
  if (!is.logical(prepare) || length(prepare) != 1L || is.na(prepare))
    stop("prepare must be TRUE or FALSE", call. = FALSE)
  refs <- ros.form.model::read_ros_catalogue_snapshot(directory, lapply(plans, `[[`, "model"))
  if (!prepare) return(refs)
  form.validation::prepare_validation_lookups(refs)

}

#' Check that a call selects one way of supplying references
#' @param references Prepared references or snapshot paths used by existing callers.
#' @param references_configuration Path to a `catalogues-sources.yaml` file.
#' @param references_snapshot Path to a saved catalogue snapshot.
#' @return Invisibly NULL.
#' @keywords internal
check_ros_reference_arguments <- function(references, references_configuration, references_snapshot) {
  if (!is.null(references_configuration) && !is.null(references_snapshot))
    stop("Supply only one of references_configuration and references_snapshot", call. = FALSE)
  if (!is.null(references) && (!is.null(references_configuration) || !is.null(references_snapshot)))
    stop("Supply references, references_configuration or references_snapshot separately", call. = FALSE)
  if (!is.null(references_configuration)) {
    form.model::require_nonempty_string(references_configuration, "references_configuration")
    if (!file.exists(references_configuration) || dir.exists(references_configuration))
      stop("references_configuration must be an existing YAML file", call. = FALSE)
  }
  invisible(NULL)
}

#' Load catalogue tables needed by the selected ROS validation plans
#' @param configuration Catalogue configuration with resolved source settings.
#' @param plans The validation plans whose references are needed.
#' @return A list of verified tables for each catalogue.
#' @keywords internal
load_ros_reference_catalogues <- function(configuration, plans) {
  lookups <- unlist(lapply(plans, function(plan) {
    attr(plan$model, "reference_lookups", exact = TRUE)
  }), recursive = FALSE, use.names = FALSE)
  groups <- split(lookups, vapply(lookups, `[[`, character(1), "catalogue"))
  lapply(groups, function(group) {
    ids <- unique(vapply(group, `[[`, character(1), "table"))
    group_name <- group[[1L]]$catalogue
    source <- configuration$catalogues[[group_name]]$source
    if (is.null(source)) stop("Missing reference source: ", group_name, call. = FALSE)
    form.model::load_catalogue_tables(ids, source)
  })
}

#' Prepare the validation indexes from configured catalogue tables
#' @param configuration Catalogue configuration used to resolve lookups.
#' @param plans Validation plans whose lookups should be prepared.
#' @param catalogue_tables The verified tables loaded by `load_ros_reference_catalogues()`.
#' @return Named references with provenance and reusable validation indexes.
#' @keywords internal
prepare_configured_ros_references <- function(configuration, plans, catalogue_tables) {
  references <- list()
  provenance <- list()
  settings <- c("matching", "ignore_case")
  for (plan in plans) {
    model <- form.model::as_form_model(form.model::form_definition(plan$model))
    prepared <- form.model::prepare_form_catalogue_lookups(model, configuration, catalogues = catalogue_tables)
    lookups <- attr(plan$model, "reference_lookups", exact = TRUE)
    for (id in names(lookups)) {
      if (!identical(lookups[[id]][settings], prepared$references[[id]]$lookup[settings]))
        stop("Catalogue lookup settings differ from the validation plan: ", id, call. = FALSE)
    }
    references[names(prepared$references)] <- prepared$references
    provenance[names(prepared$references)] <- attr(prepared$references, "provenance", exact = TRUE)
  }
  attr(references, "provenance") <- provenance
  form.validation::prepare_validation_lookups(references)
}

#' Choose the output directory for a submitted workbook
#' @param path Path to the submitted XLSX workbook.
#' @return An absolute path of the form `output/<workbook-name>-<UTC timestamp>`
#'   next to the workbook. The path is returned before the directory is created.
#' @export
create_ros_validation_output_path <- function(path) {
  path <- path.expand(path)
  workbook_directory <- normalizePath(dirname(path), winslash = "/", mustWork = TRUE)
  workbook_name <- tools::file_path_sans_ext(basename(path))
  timestamp <- format(Sys.time(), "%Y%m%dT%H%M%SZ", tz = "UTC")
  file.path(workbook_directory, "output", paste0(workbook_name, "-", timestamp))
}

#' Validate and report one workbook
#' @param path Input XLSX file, left unchanged.
#' @param directory New output directory for this input. By default, use
#'   [create_ros_validation_output_path()] to place the report next to the workbook.
#' @param plan A ROS validation plan, reusable across inputs.
#' @param references Prepared reference indexes, reusable across inputs.
#' @param references_configuration Path to the catalogue sources YAML.
#'   The ROS table definitions and lookup settings are supplied automatically.
#'   Catalogue tables are loaded from their configured sources using the cache.
#'   R securely prompts for a private catalogue password when needed.
#' @param references_snapshot Path to a verified local catalogue snapshot.
#'   Use one of `references_configuration`, `references_snapshot` or `references`.
#' @param source Input label appended to the report heading and page title, and used in CSV output; defaults to `path`.
#' @param log Function receiving timing lines; defaults to [message()].
#' @param assets_directory Report asset directory relative to this input's output directory.
#' @param report_filename HTML report basename, ending in `.html`; defaults to `index.html`.
#' @param trim_ws Trim text-cell boundaries through readxl? Defaults to TRUE.
#'   Applies regardless of declared model type; the workbook is left unchanged.
#' @return The validation result, invisibly. Writes the HTML report, summary.csv and findings.csv.
#' @details Retains actual sheet order, leading rows, blank cells, and mixed cell
#'   types. Dimensions follow cells containing data, ignoring formatting-only
#'   trailing cells. No sheets are renamed, reordered, padded to the form, or removed.
#'   Conversion runs only after structure passes.
#'   Midnight Excel dates become Date only for date fields; times are not truncated.
#'   Declared string fields become character (including logical FALSE as "FALSE");
#'   missing cells stay missing and text codes retain leading zeros.
#'   Formula caches are read as stored values without recalculation or inspection.
#'   Excel error cells and formulas without cached values become missing values.
#'   Reader warnings and encrypted/corrupt files still produce a failed read and
#'   skip every validation rule.
#'   Prepares shared CSV/HTML tables once. Logs elapsed seconds for reading,
#'   validation, report preparation, CSV export and HTML rendering,
#'   including failed stages. Reading logs sheet discovery and worksheet loading.
#'   Conversion is logged separately and excluded from validation timing.
#'   A failed read logs validation as skipped.
#' @export
validate_ros_workbook <- function(path, directory = create_ros_validation_output_path(path), plan, references = list(), source = path, log = message,
                              assets_directory = "report-assets", report_filename = "index.html", trim_ws = TRUE,
                              references_configuration = NULL, references_snapshot = NULL) {
  check_ros_reference_arguments(if (!missing(references)) references,
    references_configuration, references_snapshot)
  check_report_filename(report_filename)
  rules_plan <- plan # Public plan argument contains rules, not a batch execution plan.
  if (!inherits(rules_plan, "validation_plan")) stop("plan must come from load_ros_validation_plan()", call. = FALSE)
  if (!is.function(log)) stop("log must be a function", call. = FALSE)
  if (file.exists(directory)) stop("Output directory already exists: ", directory, call. = FALSE)
  if (!is.null(references_configuration)) {
    configuration <- ros.form.model::read_ros_catalogues_configuration(
      sources_path = references_configuration, prompt = TRUE
    )
    plans <- list(rules_plan)
    catalogue_tables <- load_ros_reference_catalogues(configuration, plans)
    references <- prepare_configured_ros_references(configuration, plans, catalogue_tables)
  }
  if (!is.null(references_snapshot))
    references <- read_ros_validation_snapshot(references_snapshot, list(rules_plan))
  result <- validate_ros_input(path, rules_plan, references, source, log, trim_ws)
  timed <- function(stage, expression) {
    started <- proc.time()[["elapsed"]]
    on.exit(log(sprintf("TIMING %s %s=%.3fs", source, stage, proc.time()[["elapsed"]] - started)))
    force(expression)
  }
  report <- timed("report.prepare", form.validation::prepare_validation_report_data(result, rules_plan$model,
    reference_provenance = attr(references, "provenance"),
    context = list(gear = result$model$form$id)))
  timed("csv", form.validation::write_validation_results_csv(report, directory))
  timed("html", {
    form.validation::write_validation_report(report, file.path(directory, report_filename),
      title = paste("ROS validation report -", result$model$form$id, "-", source),
      assets_directory = assets_directory,
      stylesheet = system.file("report", "iotc.css", package = "ros.form.validation", mustWork = TRUE),
      logo = system.file("report", "IOTC_with_text.png", package = "ros.form.validation", mustWork = TRUE))
  })
  invisible(result)
}

#' Supply a configured reader for submitted ROS forms
#'
#' Creates a callback without opening a form. Single-form validation invokes it
#' immediately; batch planning stores it for the later validation stage.
#' @param trim_ws Single logical value forwarded to readxl: trim leading and
#'   trailing whitespace in text cells, regardless of the declared field type.
#' @return A function accepting `path` and `timed`, returning the worksheet grids
#'   produced by [form.validation::read_workbook_cells()].
#' @details Embeds the logical option as a literal in the callback body. Its
#'   base environment captures no caller state, keeping serialization stable
#'   for saved batch-plan integrity checks. Native cell types and internal
#'   whitespace are unchanged. The callback does not modify the source file.
#' @keywords internal
ros_workbook_reader_supplier <- function(trim_ws) {
  if (!is.logical(trim_ws) || length(trim_ws) != 1L || is.na(trim_ws))
    stop("trim_ws must be TRUE or FALSE", call. = FALSE)
  eval(substitute(
    function(path, timed) form.validation::read_workbook_cells(path, timed, trim_ws = OPTION),
    list(OPTION = trim_ws)), envir = baseenv())
}

# Keep the ROS missing-value convention explicit in saved execution metadata.
ros_missing_value_policy <- function() {
  list(common = c("-", "NA", "NULL"), unknown = c("UNKNOWN", "UNKNOW"),
    types = c("boolean", "integer", "number", "latitude", "longitude", "date", "datetime", "email"),
    ignore_case = TRUE, preserve_unknown_references = TRUE)
}

# After reader trimming and structure checks, normalize only declared fields.
prepare_ros_validation_data <- function(data, model, reference_fields = character()) {
  policy <- ros_missing_value_policy()
  tokens <- function(field) {
    referenced <- !is.null(field$reference) || field$id %in% reference_fields
    if (!referenced && field$type %in% policy$types)
      c(policy$common, policy$unknown) else policy$common
  }
  form.validation::convert_form_field_values(data, model,
    na_strings = tokens, na_ignore_case = policy$ignore_case)
}

# Freeze custom reference-rule fields by model version and gear in the callback.
# Model-declared references are checked directly when preparing each field.
ros_preparation_supplier <- function(rules_plans) {
  reference_fields <- list()
  for (rules_plan in rules_plans) {
    form <- form.model::get_form_metadata(rules_plan$model)$form
    key <- paste(form$version, form$id, sep = "/")
    fields <- unlist(lapply(rules_plan$rules, function(rule) {
      if (!is.null(rule$parameters$reference)) rule$parameters$field else NULL
    }), use.names = FALSE)
    reference_fields[[key]] <- if (is.null(fields)) character() else unique(fields)
  }
  eval(substitute(function(data, model) {
    form <- form.model::get_form_metadata(model)$form
    prepare_ros_validation_data(data, model,
      reference_fields = FIELDS[[paste(form$version, form$id, sep = "/")]])
  }, list(FIELDS = reference_fields)), envir = asNamespace("ros.form.validation"))
}

# Single-form path: no batch plan exists, so supply a reader for this call.
validate_ros_input <- function(path, rules_plan, references, source, log, trim_ws = TRUE) {
  reader <- ros_workbook_reader_supplier(trim_ws)
  rules_plan$metadata$options$trim_ws <- trim_ws
  rules_plan$metadata$options$missing_values <- ros_missing_value_policy()
  form.validation::validate_workbook(path, rules_plan, references, source,
    config = list(blank_strings = TRUE), reader = reader,
    prepare_data = ros_preparation_supplier(list(rules_plan)), log = log)
}

# Validate the output basename before reading inputs or creating directories.
check_report_filename <- function(filename) {
  if (!is.character(filename) || length(filename) != 1L || is.na(filename) ||
      !grepl("^[A-Za-z0-9][A-Za-z0-9_.-]*\\.html$", filename)) {
    stop("report_filename must be a plain .html filename using letters, digits, dots, underscores or hyphens",
         call. = FALSE)
  }
  invisible(filename)
}
