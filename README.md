# ros.form.validation

[![Build](https://img.shields.io/github/actions/workflow/status/ultreia-io/ros.form.validation/R-CMD-check-linux-release.yaml?branch=develop&label=Build&logo=githubactions&logoColor=white)](https://github.com/ultreia-io/ros.form.validation/actions/workflows/R-CMD-check-linux-release.yaml?query=branch%3Adevelop)
[![Website](https://img.shields.io/badge/website-documentation-blue?logo=readthedocs&logoColor=white)](https://ultreia-io.github.io/ros.form.validation/index.html)
[![License](https://img.shields.io/badge/license-GPL--3-blue?logo=gnu&logoColor=white)](https://github.com/ultreia-io/ros.form.validation/blob/main/LICENSE)

[![Latest release](https://img.shields.io/github/v/release/ultreia-io/ros.form.validation?sort=date&label=Latest%20release&color=blue&logo=github&logoColor=white)](https://github.com/ultreia-io/ros.form.validation/releases/latest)
[![CRAN release](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fcrandb.r-pkg.org%2Fros.form.validation&query=%24.Version&label=CRAN%20release&color=brightgreen&logo=r&logoColor=white)](https://CRAN.R-project.org/package=ros.form.validation)

[![Coverage develop](https://img.shields.io/codecov/c/github/ultreia-io/ros.form.validation/develop?label=coverage%20develop&logo=codecov)](https://app.codecov.io/gh/ultreia-io/ros.form.validation/tree/develop)
[![Coverage main](https://img.shields.io/codecov/c/github/ultreia-io/ros.form.validation/main?label=coverage%20main&logo=codecov)](https://app.codecov.io/gh/ultreia-io/ros.form.validation/tree/main)

## About this project

> `ros.form.validation` checks longline and purse-seine forms submitted to the Indian Ocean Tuna Commission’s Regional Observer Scheme (ROS) and produces a report for each workbook.

Read the [Terminology](https://ultreia-io.github.io/ros.form.validation/terminology.html) for the terms used when validating forms and reviewing reports.

For each workbook, the validator applies the rules for its gear and form version. It checks the sheets and fields, compares submitted values with the catalogues you load through `ros.form.model`, and reports findings for review.

You can validate one form or a collection organised by year, country, gear and form version. Open the reports in your browser on your own computer. For a collection, an aggregate report links to the individual results.

## Install and use

Once `ros.form.validation` is available on CRAN (publication pending), install it with R.

```r
install.packages("ros.form.validation")
```

To install from GitHub, use `pak`. Install it first if you don’t already have it.

```r
install.packages("pak")
```

To install the latest release from GitHub, use this command.

```r
pak::pkg_install("ultreia-io/ros.form.validation@*release")
```

To try the development version, use the `develop` branch.

```r
pak::pkg_install("ultreia-io/ros.form.validation@develop")
```

Load `ros.form.validation` at the start of each R session where you use it.

```r
library(ros.form.validation)
```

## Guides

* [01 — Validate one workbook](https://ultreia-io.github.io/ros.form.validation/articles/guides-01-validate-one-workbook.html) — validate a longline workbook and inspect its report.
* [02 — Validate a batch of workbooks](https://ultreia-io.github.io/ros.form.validation/articles/guides-02-validate-batch.html) — plan or resume a batch, review the results and share the reports.
* [03 — Advanced validation options](https://ultreia-io.github.io/ros.form.validation/articles/guides-03-advanced-validation-options.html) — choose how to handle workbook values and configure a batch.

## Documentation

* [Understand results](https://ultreia-io.github.io/ros.form.validation/understand-results.html) explains statuses, findings and catalogue evidence.
* [Function reference](https://ultreia-io.github.io/ros.form.validation/reference/index.html).
* [Contributing](https://ultreia-io.github.io/ros.form.validation/CONTRIBUTING.html).
* [Maintainer guide](https://ultreia-io.github.io/ros.form.validation/DEVELOPMENT.html).
* [CI workflows](https://ultreia-io.github.io/ros.form.validation/CI.html).

## Related packages

* [ros.form.model](https://ultreia-io.github.io/ros.form.model/) supplies the versioned ROS form models and prepared catalogues.
* [form.validation](https://ultreia-io.github.io/form.validation/) runs the checks, generates reports and provides the local preview.
* [form.model](https://ultreia-io.github.io/form.model/) reads form definitions and matches values against catalogue tables.
