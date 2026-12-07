# Terminology

For terms shared across ROS packages, including *form model*, *catalogue* and *lookup*, see the [ROS form model terminology](https://ultreia-io.github.io/ros.form.model/terminology.html).

## Validating one form

| Term | Meaning |
|---|---|
| Submitted form | The Excel workbook supplied for validation. Its gear and form version determine which rules apply. |
| Validation plan | The set of checks to run for a particular gear and form version, in the order they run. The workbook structure is checked first. |
| Catalogue snapshot | A verified local copy of the code lists, registries and lookup settings used to check submitted values. Reusing the snapshot lets several forms be checked against the same catalogue data. |
| Finding | An issue a check identified in the form. It has a severity, such as error or warning, and identifies the affected sheet, field or cell when available. |
| Unfinished check | A check that could not reach a conclusion. For example, an unrecognised country code produces a finding. If the country list is unavailable, the check is unfinished. |
| Validation status | The overall result for the form. **Valid** means the checks completed without errors. **Invalid** means a check found an error. **Incomplete** means some checks could not finish, and the form may also have findings. **Failed** means an execution failure prevented successful validation. |
| Individual report | The report for one submitted form. It shows the validation status, findings and any unfinished checks. |

## Validating a collection

| Term | Meaning |
|---|---|
| Batch plan | The saved list of forms selected for a run, together with the rules, catalogue data and settings used to validate them. |
| Batch | One run of a batch plan. Each form keeps its own result, so you can resume the run and review forms individually. |
| Aggregate report | A summary across several forms. It shows how many forms have each status and links to the individual reports where you can investigate a finding. |
| Publication | A folder containing the aggregate and individual reports and the files they need. You can browse it on your computer with `form.validation::preview_validation_report()` or share the whole folder. |
