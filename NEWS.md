# ros.form.validation 0.7.1

* [feature] Print a browser-ready file URL when a standalone workbook report or batch publication is ready.

# ros.form.validation 0.7.0

* [dependencies] Require `form.validation` 0.14.0 to fix long paths when generating batch reports on Windows.
* [feature] Open standalone HTML reports without a web server. Individual reports are standalone by default. For batches, set `standalone = TRUE` independently for workbook reports and the full publication.
* [feature] Share an individual report or a complete batch publication as a ZIP file with `write_ros_validation_report_zip()` or `write_ros_batch_publication_zip()`.

# ros.form.validation 0.6.0

* [dependencies] Require `form.model` 0.14.0.
* [dependencies] Require `form.validation` 0.13.0.
* [dependencies] Require `ros.form.model` 0.8.0.
* [rules] Use the model's trip ID pattern and warning severity for LL and PS 4.0.0 to 4.2.0.
* [rules] Report table row counts from the validation engine.
* [feature] Use `settings` as the third argument of business callbacks.
* [feature] Open saved workbook and batch reports with `preview_ros_validation_report()`.
* [docs] Update the callback help and the advanced validation guide.
* [docs] Adapt the workbook and batch validation guides for the training archive.
* [build] Reuse the checked package for platform checks, site builds and releases.

# ros.form.validation 0.5.0

* [rules] Store structure and content checks in one generated YAML file per form.
* [rules] Load generated and business rules directly from their YAML files.
* [rules] Run structure checks before content checks, including business rules.
* [rules] Use common rule IDs and stage-specific callbacks.
* [rules] Write `{}` for generated rules without parameters.
* [rules] Warn when a supplied trip ID fails the ROS format.
* [feature] Discover batch filters from workbook paths and allow named batch directories.
* [feature] Pass catalogues loaded by `ros.form.model` to workbook validation and batch planning.
* [feature] Group published catalogue evidence by catalogue.
* [docs] Explain how to validate one workbook or a batch and review the reports locally.
* [dependencies] Require `form.model` 0.11.0.
* [dependencies] Require `form.validation` 0.11.0.
* [dependencies] Require `ros.form.model` 0.7.0.
* [build] Improve CI for package checks, releases and website builds.

# ros.form.validation 0.4.0

* Align LL and PS 4.2.0 validation with the revised forms.
* Correct form version checks for LL and PS 4.1.0 and 4.2.0.
* Update `form.validation` from 0.4.0 to 0.6.0.
* Update `ros.form.model` from 0.2.0 to 0.3.0.

# ros.form.validation 0.3.0

* Check model-declared code lists, registries and primary keys in ROS forms 3.3.0, 4.0.0 and 4.1.0.
* Load verified code-list and registry snapshots with `form.references`, using shared ROS aliases.
* Show missing and duplicate primary-key values in individual and aggregate evidence reports.
* Run batch validation and report generation with configurable parallel workers.
* Use lowercase `ll` and `ps` form identifiers throughout the workflow.
* Use `form.model` 0.4.0, `form.validation` 0.4.0, `form.references` 0.1.0 and `ros.form.model` 0.2.0.

# ros.form.validation 0.2.0

* Add contextual evidence reports to forms and aggregates, with publication timestamps and ancestor navigation.
* Report table row counts as information and warn about internal blank rows.
* Update to `form.model` 0.3.1, `form.validation` 0.3.0 and `ros.form.model` 0.1.1.
* Prepare for CRAN submission: include generated help, preserve the vignette index and update maintainer details.
* Improve website branding, documentation links and contributor guidance.
* Update Linux CI containers and website dependency caching.

# ros.form.validation 0.1.0

* Validate LL and PS forms for versions 3.3.0, 4.0.0 and 4.1.0.
* Use `form.model` 0.3.0 and `form.validation` 0.2.1.
* Check structure, field values and ROS business rules with version-specific references.
* Prepare submitted values through trimming, type conversion and missing-value handling.
* Report META content issues as warnings by default, with an option to retain errors.
* Run resumable batches and rebuild reports without repeating validation.
* Produce individual, aggregate and evidence reports with CSV downloads.
* Publish verified reports with timestamps and optional comments.
