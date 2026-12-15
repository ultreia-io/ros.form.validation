# Understand validation results

Use this guide when reviewing an individual report or an aggregate covering several submitted forms.

## Read the status first

| Status     | Meaning                                                     | Next action                                 |
|------------|-------------------------------------------------------------|---------------------------------------------|
| Valid      | Validation completed without error findings.                 | Review any warnings.                        |
| Invalid    | Validation established a problem that prevents acceptance.   | Review errors and correct the form.          |
| Incomplete | Some checks could not finish. Other findings may also exist. | Resolve unfinished checks and review errors. |
| Failed     | An execution failure prevented successful validation.        | Investigate the failure before rerunning.    |

Passing structure means the form can proceed to later checks; it does not mean the submitted data is valid.

An incomplete result can contain many errors. Follow up both the findings and the unfinished checks.

## Review a collection

Use the status and finding cards to open the relevant detail tab with its filter already applied.

The Warning findings card shows the META handling recorded when the batch was planned.

The Forms table links to individual reports. Model version identifies which definition was used.

Validation findings are grouped by sheet. Select a sheet tab, then filter by field, severity, value or message.

Occurrences count findings; affected forms count submissions. Several findings can come from one form.

Use **Reset filters** to remove the applied filters before reviewing the full table again.

Use the page-size selector for longer lists and **Export CSV** to download the table view.

## Review one form

Use the sheet tabs to find errors and warnings. Detailed findings give the source row and column where available.

Values preserve visible spacing so differences such as trailing spaces can be spotted.

Use the breadcrumb to return to any ancestor aggregate report.

## Follow up unfinished checks

These describe checks that could not complete, such as unavailable catalogue values or unresolved rule mappings.

Use the sheet, field and message to identify the affected check. Some failures apply to the whole form.

Send catalogue or rule problems to the IOTC validation maintainer, with the report and model version.

Send incorrect submitted values to the form provider. A rule problem is not evidence that a submitted value is wrong.

## Use code-list evidence

Open **Code-list evidence** from an aggregate report's Resources section.

Select a rejected value to find affected forms, sheets, fields and source cells.

The Codes CSV summarises rejected values. The Evidence CSV provides locations for follow-up with providers.

Compare the value with the approved list before deciding whether the submission or catalogue needs correction.

A rejected value alone does not justify adding a new code. Missing lists and unresolved mappings appear in unfinished checks.

## Use registry evidence

Open **Registry evidence** from an aggregate report's Resources section.

Review errors and warnings for submitted values with no match or multiple matches in a registry.

Select a value to see affected forms, model versions, sheets, fields and exact cell ranges.

The Values CSV summarises cases. The Evidence CSV lists source locations, severity and the reason for review.

Compare each case with the approved registry before changing a form, a registry entry or the matching rules.

Missing registry snapshots and checks that could not finish remain in unfinished checks.

## Review conversion errors

Open **Conversion errors** from an aggregate report's Resources section.

Review rejected values by model version, sheet, field and expected type. Select a value to inspect its source cells.

The report includes number, integer, boolean and temporal type failures, including META warnings.

Values are preserved exactly as recorded. No trimming or coercion is performed, and validation is not rerun.

Use Values CSV for grouped cases and Evidence CSV for affected forms and cells when comparing later batches.

## Download resources

Individual reports provide Summary CSV and Findings CSV downloads.

Aggregate reports provide Forms, Issues and Execution CSV downloads for their scope.

Single-workbook reports open offline by default. Batch publications use HTTP by default. Set `standalone = TRUE` when preparing a batch publication to open it offline. Keep the evidence subdirectories with the main page.

## Optional keys and empty information

LL hauling biteoffs use optional unique keys in versions 3.3.0 through 4.2.0.
LL branchline configurations use them in versions 4.0.0 through 4.2.0.
Only complete keys are checked for duplicates; missing optional components are allowed.
Duplicate complete keys remain errors, and parent relationships are still checked.

The `at_least_one` warning identifies populated rows that supply no selected detail.
For biteoffs, a row with trip and set identifiers but no configuration or biteoff count receives this warning.
A supplied configuration or count, including zero, prevents this warning.
For branchline configurations, any supplied non-parent field prevents the warning.
Entirely empty rows do not trigger it; other mandatory-field checks still apply.

These findings appear in the report and findings CSV under `unique_key` and `at_least_one` rule IDs.
