# Maintainer guide

`develop` is the integration branch. `main` contains releases. Implementation branches use `feature/`.

## Code organization

All files under `R/` share the package namespace.

| File | Responsibility |
|---|---|
| `batch.R` | Validate a collection of submitted forms with `run_ros_validation_batch()`. |
| `business.R` | Implement callbacks for registry checks and unresolved rule definitions. |
| `inputs.R` | Discover workbooks, select prepared catalogue indexes and prepare individual forms for validation. |
| `pipeline.R` | Run a saved batch plan, write its reports and build its publication. |
| `plan.R` | Create and read batch plans with the selected inputs, rules and catalogue data. |
| `publication.R` | Prepare the publication directory and add titles and breadcrumbs to its reports. |
| `report.R` | Render the HTML report for one validation result. |
| `validation.R` | Load the validation plan for a gear and form version and apply it to submitted data. |

## Validation rules

Each directory under `inst/rules/<version>/` contains a generated file and an optional business file per gear.

| File | Contents |
|---|---|
| `<gear>-generated-validation.yaml` | Generated structure and field rules. |
| `<gear>-business-validation.yaml` | Handwritten ROS business checks. |

Single-workbook and batch validation load these saved rules by gear and version. The in-memory form model locates the fields. The saved YAML supplies the rules to execute.

After a change to a ROS form model, regenerate the rules for the affected version. For example, run the following command for version 3.3.0.

```sh
Rscript tools/generate-validation.R --version 3.3.0
```

The generator preserves the handwritten business file. To extend a validation plan, pass additional business files to `load_ros_validation_plan()` with `business` and callbacks with `checks`.

## Batch validation and publication

* **`form.validation`** saves batch plans, runs and resumes validation, stores results, renders reports and prepares publications.
* **`ros.form.validation`** finds submitted forms, selects their ROS form models and catalogues, groups reports, applies IOTC branding and handles uploads.

### From submitted forms to a publication

| Stage | What happens |
|---|---|
| Plan | Scan the inputs once. Record their hashes, the jobs, form models, rules and catalogue values. Jobs with no forms retain their catalogue settings and skip index preparation. Create a new plan if an input changes. |
| Validate | Run the planned checks and save each form’s typed result under `validation/results/`. |
| Report | Read the saved results to generate individual and aggregate reports. Reports can be regenerated independently of validation. |
| Prepare publication | Verify stage completion, checksums, report counts and links. Add report navigation and write the publication manifest. |

### Files to keep and share

| File or directory | Purpose |
|---|---|
| `plan.rds` and `resources/` | Keep these with the local batch. They contain private paths and the resources saved when planning. |
| `plan.json` | Describes the batch using relative input paths and grouping information. The published copy also includes validation statuses and report links. |
| `publication.json` | Lists the files prepared for sharing and their SHA-256 checksums. |

### Report navigation and assets

An individual report accepts a parent aggregate URL through `parent_report`. Use `parent_report = NULL` for a standalone report. When preparing a publication, the package adds breadcrumbs to each copied report so readers can navigate to every parent aggregate. The links use the configured report filename.

HTML templates, JavaScript and CSS are maintained as separate resources. Shared assets have filenames derived from their contents.

## Local verification

Install the dependency versions declared in `DESCRIPTION`, the development tools and LaTeX. Run the check from the package root.

```sh
Rscript tools/check.R
```

| Step | What to review |
|---|---|
| Generate documentation | Review changes to `man/*.Rd` and `NAMESPACE`. Commit them with the R source changes that generated them. |
| Run tests | Exercise ROS rules, workbook validation and publication using synthetic local data. |
| Build and check the package | The script builds the source archive and runs `R CMD check --as-cran`, including CRAN incoming checks and the PDF manual. It uses the same CRAN mirror as CI. Find the archive under `build/` and the results in `build/ros.form.validation.Rcheck/00check.log`. |
| Build the website | Open `docs/index.html` to review the rendered documentation. |

### GitHub Actions checks

Local and CI checks share the CRAN mirror settings in `tools/check.Renviron`. CI fails on errors, warnings, or an incomplete check.

See [CI workflows](https://github.com/ultreia-io/ros.form.validation/blob/develop/.github/CI.md) for the triggers, artifacts and diagram of each of the eight workflows.
The README links to the coverage reports for `develop` and `main`.

## GitHub Release

1. **Prepare the release on `develop`:**

   1. **Prepare the release files:** update the version in `DESCRIPTION`, finalize `NEWS.md` and documentation, and prepare `cran-comments.md` for a CRAN submission.
   2. **Perform the [local checks](#local-verification).**
   3. **Commit the changes:** use `[ros.form.validation] Release <version>`.
   4. **Push the release commit.**

2. **Start the release on GitHub:**

   1. Open **Actions → Release - Start**.
   2. Click **Run workflow**, select `develop`, then click **Run workflow** to confirm.
   3. Wait for Release - Start to confirm the checks, record the `checked-package` artifact ID and open the release PR.

3. **Merge the release PR:**

   1. Review the release PR and click **Merge pull request**, then **Confirm merge**.
   2. Merging automatically starts the **Release - Finish** workflow.

**Release - Finish** verifies that the merged files match the checked commit. It publishes the checked
R package (`.tar.gz`) and its checksum file (`.tar.gz.sha256`) on GitHub and deploys the documentation.

### Enable CRAN submission

Leave CRAN submission disabled until the package and its required dependencies are ready for CRAN.

1. Open the repository's **Settings → Secrets and variables → Actions → Variables**.
2. Click **New repository variable** and set `SUBMIT_TO_CRAN` to `true`.

To disable submission, remove the variable or set it to `false`.

## Manual CRAN submission

Use this fallback only if the release has not already been submitted by CI.

Start from a clean working tree. Replace `version` with the release version to submit.

```sh
# Fetch the published release tags.
git fetch origin --tags
# Check out the release tag.
git switch --detach version
```

Run these commands in R from the package root, with `devtools` installed.

```r
# Build and run R CMD check --as-cran, including the PDF manual and incoming checks.
devtools::check(args = "--as-cran", manual = TRUE, remote = TRUE, error_on = "warning")

# After resolving errors and warnings and reviewing NOTES, submit the release to CRAN.
devtools::submit_cran()
```

This manual route rebuilds from the release tag. CI submits the package published on GitHub.

Confirm CRAN's email, then wait for its checks and response.