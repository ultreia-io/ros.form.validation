write_synthetic_catalogue <- function(directory, lookups) {
  dir.create(directory)
  tables <- split(lookups, vapply(lookups, `[[`, character(1), "table"))
  inventory <- lapply(names(tables), function(table) {
    columns <- unique(vapply(tables[[table]], `[[`, character(1), "column"))
    values <- rep("TEST", length(columns))
    names(values) <- columns
    values[columns == "full_name"] <- "Example Contact"
    values[columns == "email"] <- "contact@example.org"
    if (table == "refs_admin.countries") values["code"] <- "FRA"
    filename <- paste0(table, ".csv")
    path <- file.path(directory, filename)
    utils::write.csv(as.data.frame(as.list(values)), path, row.names = FALSE)
    data.frame(domain = sub("[.].*$", "", table), id = table, csv_path = filename,
      version = "1.0.0", updated_at = "2024-01-01", published_at = "2024-01-01T00:00:00Z",
      sha256 = digest::digest(file = path, algo = "sha256"))
  })
  inventory_path <- file.path(directory, "catalogue.csv")
  utils::write.csv(do.call(rbind, inventory), inventory_path, row.names = FALSE)
  yaml::write_yaml(list(published_at = "2024-01-01T00:00:00Z",
    sha256 = digest::digest(file = inventory_path, algo = "sha256")),
    file.path(directory, "catalogue.yaml"))
  form.model::create_catalogue_source(directory, cache = paste0(directory, "-cache"))
}

synthetic_ros_submission <- function(root, from_rds = TRUE) {
  version <- ros.form.model::ROS_FORM_VERSION_4_2_0
  gear <- ros.form.model::ROS_GEAR_PS
  plan <- load_ros_validation_plan(gear, version, meta_as_warnings = FALSE)
  lookups <- attr(plan$model, "reference_lookups", exact = TRUE)
  catalogues <- split(lookups, vapply(lookups, `[[`, character(1), "catalogue"))
  write_synthetic_catalogue(file.path(root, "code-lists"), catalogues$code_lists)
  write_synthetic_catalogue(file.path(root, "registries"), catalogues$registries)
  configuration_path <- file.path(root, "catalogues-sources.yaml")
  yaml::write_yaml(list(schema_version = "1.0.0", catalogues = list(
    code_lists = list(url = "code-lists", cache = "code-lists-cache"),
    registries = list(url = "registries", cache = "registries-cache")
  )), configuration_path)
  input <- file.path(root, "inputs")
  workbook_directory <- file.path(input, "2024", "EU-FRANCE", toupper(gear), paste0("v", version))
  dir.create(workbook_directory, recursive = TRUE)
  workbook_path <- file.path(workbook_directory, "synthetic.xlsx")
  workbook <- openxlsx::createWorkbook()
  sheets <- form.model::form_definition(plan$model)$sheets

  # Populate META and add headers to establish the physical size of the table sheets.
  for (sheet_name in names(sheets)) {
    openxlsx::addWorksheet(workbook, sheet_name)
    sheet <- sheets[[sheet_name]]
    if (sheet$layout$kind == "table") {
      openxlsx::writeData(workbook, sheet_name, t(names(sheet$fields)),
        startRow = sheet$layout$start_row - 1L, colNames = FALSE)
    }
  }
  meta_values <- list(D4 = "ROS-PS", G4 = version, D9 = "Example Contact",
    D10 = "contact@example.org", G9 = "Example Organisation",
    D12 = "2024-01-01", D13 = "2024-01-02", D18 = 2024L,
    D19 = "TEST", D20 = "ZZZ", D21 = "TEST")
  for (cell in names(meta_values)) {
    openxlsx::writeData(workbook, "META", meta_values[[cell]], xy = c(
      openxlsx::convertFromExcelRef(cell), as.integer(sub("^[A-Z]+", "", cell))),
      colNames = FALSE)
  }
  openxlsx::saveWorkbook(workbook, workbook_path)
  catalogues <- ros.form.model::load_ros_catalogues(list(plan$model), sources_path = configuration_path)
  if (from_rds) {
    path <- file.path(root, "catalogues.rds")
    form.model::write_catalogues(catalogues, path)
    catalogues <- readRDS(path)
  }
  list(catalogues = catalogues, version = version, gear = gear, plan = plan,
    input = input, workbook = workbook_path, configuration = configuration_path)
}
