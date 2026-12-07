# Run from ros.form.validation with its declared dependencies installed.
pkgload::load_all(".", quiet = TRUE)
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 2L || args[[1L]] != "--version")
  stop("Usage: Rscript tools/generate-validation.R --version <form-version>", call. = FALSE)
version <- args[[2L]]
output <- file.path("inst", "rules", version)
for (name in ros.form.model::ROS_AVAILABLE_GEARS) {
  model <- ros.form.model::resolve_ros_lookups(ros.form.model::load_ros_form_model(name, version))
  generated <- paste0(name, "-generated-validation.yaml")
  form.validation::write_validation_rules(model, file.path(output, generated),
    version = "1.0.0", overwrite = TRUE)
}
