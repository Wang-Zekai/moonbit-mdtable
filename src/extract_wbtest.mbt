///|
test "extract tables from document with locations" {
  let doc = "# 报告\n\n| a | b |\n|---|---:|\n| 1 | 2 |\n\n正文\n\n| x |\n|---|\n| y |\n"
  let tables = extract_tables(doc)
  assert_eq(tables.length(), 2)
  assert_eq(tables[0].start_line, 3)
  assert_eq(tables[0].end_line, 5)
  assert_eq(tables[0].table.rows[0], ["1", "2"])
  assert_eq(tables[1].start_line, 9)
  assert_eq(count_tables(doc), 2)
}

///|
test "extract ignores fenced code blocks" {
  let doc = "```\n| a |\n|---|\n| 1 |\n```\n| b |\n|---|\n| 2 |"
  let tables = extract_tables(doc)
  assert_eq(tables.length(), 1)
  assert_eq(tables[0].table.header[0], "b")
}

///|
test "multi-backtick code span keeps pipes literal" {
  let t = parse("| a | b |\n|---|---|\n| ``x `|` y`` | z |")
  assert_eq(t.rows[0][0], "``x `|` y``")
  assert_eq(t.rows[0][1], "z")
  assert_eq(has_table_pipe("`a|b`"), false)
  assert_eq(has_table_pipe("a | b"), true)
  assert_eq(is_delimiter_row("|:--|--:|"), true)
  assert_eq(is_delimiter_row("| a | b |"), false)
}

///|
test "replace_table splices rendered table back" {
  let doc = "前\n| a |\n|---|\n| 1 |\n后"
  let t = parse("| a |\n|---|\n| 2 |")
  let out = replace_table(doc, 0, t)
  assert_eq(out.contains("2"), true)
  assert_eq(out.contains("前"), true)
  assert_eq(out.contains("后"), true)
  assert_eq(replace_table(doc, 5, t), doc)
  assert_eq(try_parse("not a table"), None)
}
