///|
test "edge empty body single column" {
  let t = parse("| only |\n|---|")
  assert_eq(t.row_count(), 0)
  assert_eq(t.render(), "| only |\n| ---- |")
  assert_eq(parse(t.render()).row_count(), 0)
  assert_eq(t.head(5).row_count(), 0)
  assert_eq(t.sum(0), 0.0)
}

///|
test "edge crlf and blank lines" {
  let t = parse("\r\n| a | b |\r\n|---|---|\r\n| 1 | 2 |\r\n")
  assert_eq(t.rows[0], ["1", "2"])
  let doc = "x\r\n| a |\r\n|---|\r\n| 1 |\r\n"
  assert_eq(extract_tables(doc).length(), 1)
}

///|
test "edge long cell and wide chars roundtrip" {
  let long = "这是一个非常长的中文单元格内容用来测试对齐"
  let t = make_table(["列", "v"], [[long, "1"], ["短", "22"]])
  let out = t.render()
  assert_eq(parse(out).rows[0][0], long)
  assert_eq(parse(out).render(), out)
  assert_eq(truncate_width(long, 7), "这是一…")
}

///|
test "edge escaped pipe render roundtrip" {
  let t = parse("| a |\n|---|\n| x \\| y |")
  assert_eq(t.rows[0][0], "x | y")
  let out = t.render()
  assert_eq(out.contains("x \\| y"), true)
  assert_eq(parse(out).rows[0][0], "x | y")
}

///|
test "edge operations on missing columns are no-ops" {
  let t = parse("| a |\n|---|\n| 1 |")
  assert_eq(t.drop_column(0).column_count(), 1)
  assert_eq(t.rename_column(5, "x").header[0], "a")
  assert_eq(t.map_column(5, fn(s) { s }).rows[0][0], "1")
  assert_eq(t.select_columns([9]).column_count(), 1)
  assert_eq(t.column(9).length(), 0)
  assert_eq(t.infer_type(9), Empty)
}
