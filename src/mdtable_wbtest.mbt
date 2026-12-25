///|
test "parse basic table with alignments" {
  let t = parse(
    "| 模型 | EM | 备注 |\n| :--- | ---: | :---: |\n| Qwen3-4B | 44.92 | 基线 |\n| 递归 OV | 46.33 | 多跳检索 |",
  )
  assert_eq(t.column_count(), 3)
  assert_eq(t.row_count(), 2)
  assert_eq(t.header[0], "模型")
  assert_eq(t.aligns[0], Left)
  assert_eq(t.aligns[1], Right)
  assert_eq(t.aligns[2], Center)
  assert_eq(t.rows[1][0], "递归 OV")
}

///|
test "parse without edge pipes, pad short rows" {
  let t = parse("a | b\n--- | ---\n1\n2 | 3")
  assert_eq(t.rows[0], ["1", ""])
  assert_eq(t.rows[1], ["2", "3"])
}

///|
test "parse escaped pipe and code span pipe" {
  let t = parse("| a | b |\n|---|---|\n| x \\| y | `p|q` |")
  assert_eq(t.rows[0][0], "x | y")
  assert_eq(t.rows[0][1], "`p|q`")
}

///|
test "parse errors" {
  let mut failed = 0
  ignore(parse("")) catch {
    ParseError(_) => failed += 1
  }
  ignore(parse("| a |\n| nope |")) catch {
    ParseError(_) => failed += 1
  }
  ignore(parse("| a | b |\n|---|")) catch {
    ParseError(_) => failed += 1
  }
  ignore(parse("| a |\n|---|\n| 1 | 2 |")) catch {
    ParseError(_) => failed += 1
  }
  assert_eq(failed, 4)
}

///|
test "display width CJK" {
  assert_eq(display_width("abc"), 3)
  assert_eq(display_width("模型"), 4)
  assert_eq(display_width("递归 OV"), 7)
  assert_eq(display_width("ＡＢ"), 4)
}

///|
test "render aligns CJK and is idempotent" {
  let t = parse(
    "| 模型 | EM | 备注 |\n|---|---:|---|\n|Qwen3-4B|44.92|基线|\n|递归 OV|46.33|多跳检索|",
  )
  let out = t.render()
  let expected = "| 模型     |    EM | 备注     |\n| -------- | ----: | -------- |\n| Qwen3-4B | 44.92 | 基线     |\n| 递归 OV  | 46.33 | 多跳检索 |"
  assert_eq(out, expected)
  assert_eq(parse(out).render(), out)
}

///|
test "sort_by numeric and text" {
  let t = parse(
    "| name | score |\n|---|---:|\n| b | 10 |\n| a | 2 |\n| c | -1.5 |",
  )
  let sorted = t.sort_by(1, numeric=true)
  assert_eq(sorted.rows[0][0], "c")
  assert_eq(sorted.rows[1][0], "a")
  assert_eq(sorted.rows[2][0], "b")
  let desc = t.sort_by(1, numeric=true, descending=true)
  assert_eq(desc.rows[0][0], "b")
  let by_name = t.sort_by(0)
  assert_eq(by_name.rows[0][0], "a")
  // Original unchanged, out-of-range col is a no-op.
  assert_eq(t.rows[0][0], "b")
  assert_eq(t.sort_by(9).rows[0][0], "b")
}

///|
test "sort_by numeric puts non-numeric last" {
  let t = parse("| n |\n|---|\n| x |\n| 3 |\n| 1e2 |")
  let sorted = t.sort_by(0, numeric=true)
  assert_eq(sorted.rows[0][0], "3")
  assert_eq(sorted.rows[1][0], "1e2")
  assert_eq(sorted.rows[2][0], "x")
}

///|
test "sort_by numeric descending keeps non-numeric last" {
  let t = parse("| n |\n|---|\n| x |\n| 3 |\n| 10 |\n| abc |")
  let desc = t.sort_by(0, numeric=true, descending=true)
  assert_eq(desc.rows[0][0], "10")
  assert_eq(desc.rows[1][0], "3")
  assert_eq(desc.rows[2][0], "x")
  assert_eq(desc.rows[3][0], "abc")
  let asc = t.sort_by(0, numeric=true)
  assert_eq(asc.rows[3][0], "x")
}
