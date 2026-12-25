///|
test "render compact and no outer pipes roundtrip" {
  let t = parse("| 模型 | EM |\n|:---|---:|\n| 递归 OV | 46.33 |")
  let compact = t.render_as(Compact)
  assert_eq(compact.contains(":--"), true)
  assert_eq(parse(compact).rows[0][0], "递归 OV")
  let bare = t.render_as(NoOuterPipes)
  assert_eq(bare.has_prefix("|"), false)
  assert_eq(parse(bare).header[1], "EM")
  assert_eq(t.render_as(Pretty), t.render())
}

///|
test "render ascii html json" {
  let t = parse("| name | score |\n|---|---:|\n| a<b | 2 |")
  let ascii = t.render_as(Ascii)
  assert_eq(ascii.has_prefix("+"), true)
  assert_eq(ascii.contains("a<b"), true)
  let html = t.render_as(Html)
  assert_eq(html.contains("a&lt;b"), true)
  assert_eq(html.contains("text-align:right"), true)
  let json = t.render_as(Json)
  assert_eq(json.contains("\"name\": \"a<b\""), true)
  assert_eq(escape_json("a\"b\n"), "\"a\\\"b\\n\"")
  assert_eq(escape_cell("x|y"), "x\\|y")
  assert_eq(escape_cell("`x|y`"), "`x|y`")
}

///|
test "render aligns emoji and zero-width by text_width" {
  // 😀 is double-width, combining acute is zero-width; the old
  // display_width counted both as 1 and misaligned the column.
  let t = parse("| a | b |\n|---|---|\n| 😀 | x |\n| e\u{301} | yy |")
  let out = t.render()
  let lines = split_lines(out)
  assert_eq(text_width(lines[0]), text_width(lines[2]))
  assert_eq(text_width(lines[0]), text_width(lines[3]))
  assert_eq(parse(out).render(), out)
  let ascii = t.render_as(Ascii)
  let alines = split_lines(ascii)
  assert_eq(text_width(alines[0]), text_width(alines[2]))
}
