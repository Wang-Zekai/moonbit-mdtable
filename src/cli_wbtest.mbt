///|
test "cli format sort convert" {
  let input = "| name | score |\\n|---|---:|\\n| b | 10 |\\n| a | 2 |"
  let formatted = run_cli(["format", "--input", input])
  assert_eq(formatted.exit_code, 0)
  assert_eq(formatted.output.contains("| b    |"), true)
  let sorted = run_cli(["sort", "--col", "1", "--numeric", "--input", input])
  assert_eq(sorted.output.contains("| a    |     2 |"), true)
  let csv = run_cli(["csv", "--input", input])
  assert_eq(csv.output, "name,score\nb,10\na,2")
  let back = run_cli(["from-csv", "--input", "x,y\\n1,2"])
  assert_eq(back.output.contains("| x   | y   |"), true)
}

///|
test "cli check stats extract errors" {
  let bad = run_cli(["check", "--input", "| a | b |\\n|---|"])
  assert_eq(bad.exit_code, 1)
  let good = run_cli(["check", "--input", "| a |\\n|---|\\n| 1 |"])
  assert_eq(good.exit_code, 0)
  let stats = run_cli(["stats", "--input", "| v |\\n|---:|\\n| 2 |\\n| 4 |"])
  assert_eq(stats.output.contains("sum=6"), true)
  let extracted = run_cli(["extract", "--input", "text\\n| a |\\n|---|\\n| 1 |"])
  assert_eq(extracted.output.contains("lines 2-4"), true)
  assert_eq(run_cli(["nope"]).exit_code, 2)
  assert_eq(run_cli(["--bogus"]).exit_code, 2)
  assert_eq(run_cli(["version"]).output.contains(CLI_VERSION), true)
  assert_eq(decode_escapes("a\\nb\\tc"), "a\nb\tc")
  assert_eq(run_cli([]).exit_code, 0)
}

///|
test "cli sort --total appends total after sorting" {
  let input = "| name | score |\\n|---|---:|\\n| b | 10 |\\n| a | 2 |"
  let out = run_cli([
    "sort", "--col", "1", "--numeric", "--desc", "--total", "--input", input,
  ])
  assert_eq(out.exit_code, 0)
  let lines = split_lines(out.output)
  // Sorted desc: b(10), a(2); total (12) stays last, not sorted first.
  assert_eq(lines[2].contains("b"), true)
  assert_eq(lines[3].contains("a"), true)
  assert_eq(lines[4].contains("12"), true)
}

///|
test "cli --help --version and empty input" {
  assert_eq(run_cli(["--help"]).exit_code, 0)
  assert_eq(run_cli(["--help"]).output.contains("Usage"), true)
  assert_eq(run_cli(["-h"]).exit_code, 0)
  assert_eq(run_cli(["format", "--help"]).exit_code, 0)
  assert_eq(run_cli(["--version"]).exit_code, 0)
  assert_eq(run_cli(["--version"]).output.contains(CLI_VERSION), true)
  // Explicit empty/blank input is an error, not the demo table.
  assert_eq(run_cli(["format", "--input", ""]).exit_code, 2)
  assert_eq(run_cli(["format", "--input", "  \\n "]).exit_code, 2)
  assert_eq(run_cli(["--input", ""]).output.contains("empty"), true)
  // No --input at all still runs the demo.
  assert_eq(run_cli([]).exit_code, 0)
}
