///|
test "diagnose reports all problems" {
  let diags = diagnose(
    "| a | a |  |\n|---| nope |---|\n| 1 |\n| 1 | 2 | 3 | 4 |",
  )
  assert_eq(has_errors(diags), true)
  let text = format_diagnostics(diags)
  assert_eq(text.contains("duplicate header"), true)
  assert_eq(text.contains("invalid delimiter"), true)
  assert_eq(text.contains("empty header"), true)
  assert_eq(diagnose("| a |\n|---|\n| 1 |").length(), 0)
  assert_eq(diagnose("")[0].severity, Error)
  assert_eq(diagnose("| a |")[0].message.contains("delimiter"), true)
}

///|
test "validate parsed table" {
  let t = parse("| n | v |\n|---|---|\n| a | 1 |\n| b | x |\n| c |  |")
  let diags = t.validate()
  let text = format_diagnostics(diags)
  assert_eq(text.contains("empty cell"), true)
  assert_eq(text.contains("mixes"), true)
  assert_eq(has_errors(diags), false)
  assert_eq(diags[0].to_string().contains("line"), true)
}
