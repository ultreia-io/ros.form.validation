test_that("the ROS plan binds business callbacks by stage and control name", {
  business <- tempfile(fileext = ".yaml")
  on.exit(unlink(business))
  writeLines(c(
    'schema_version: "1.0.0"',
    'rules_version: "1.0.0"',
    'model: {id: ll, version: "4.0.0"}',
    'stages:',
    '  structure:',
    '    META/inspect: {}',
    '  content:',
    '    O-INFO/observed_trip_id/inspect_field:',
    '      inputs: {trip: O-INFO.observed_trip_id}'
  ), business)
  rule_structure_inspect <- function(inputs, context, parameters) NULL
  rule_content_inspect_field <- function(inputs, context, parameters) NULL
  checks <- list(rule_structure_inspect = rule_structure_inspect,
    rule_content_inspect_field = rule_content_inspect_field)

  plan <- load_ros_validation_plan("ll", "4.0.0", business = business, checks = checks)
  rules <- Filter(function(rule) rule$id %in%
    c("META/inspect", "O-INFO/observed_trip_id/inspect_field"), plan$rules)
  expect_identical(lapply(rules, `[[`, "check"), unname(checks))
  expect_identical(rules[[2L]]$inputs, list(trip = "O-INFO.observed_trip_id"))
})
