///|
fn sample() -> Table raise ParseError {
  parse(
    "| name | score | note |\n|---|---:|---|\n| a | 2 | x |\n| b | 10 | y |",
  )
}

///|
test "column lookup and select" {
  let t = sample()
  assert_eq(t.column_index(" score "), 1)
  assert_eq(t.column_index("nope"), -1)
  assert_eq(t.has_column("name"), true)
  assert_eq(t.column_named("score"), ["2", "10"])
  let sel = t.select_named(["note", "name"])
  assert_eq(sel.header, ["note", "name"])
  assert_eq(sel.rows[1], ["y", "b"])
  assert_eq(t.drop_named("note").column_count(), 2)
  assert_eq(t.drop_column(9).column_count(), 3)
}

///|
test "insert append rename move map" {
  let t = sample()
  let ins = t.insert_column(1, "rank", ["1"], align=Center)
  assert_eq(ins.header, ["name", "rank", "score", "note"])
  assert_eq(ins.rows[0][1], "1")
  assert_eq(ins.rows[1][1], "")
  assert_eq(ins.aligns[1], Center)
  let app = t.append_column("extra", ["p", "q"])
  assert_eq(app.rows[1][3], "q")
  assert_eq(t.rename_named("name", "模型").header[0], "模型")
  assert_eq(t.move_column(2, 0).header, ["note", "name", "score"])
  let mapped = t.map_column(0, fn(s) { s + "!" })
  assert_eq(mapped.rows[0][0], "a!")
  assert_eq(t.rows[0][0], "a")
}

///|
test "set cell align and transpose" {
  let t = sample()
  assert_eq(t.set_cell(0, 1, "99").cell(0, 1), "99")
  assert_eq(t.cell(9, 9), "")
  assert_eq(t.set_align(0, Right).aligns[0], Right)
  let tr = t.transpose(corner="field")
  assert_eq(tr.header, ["field", "a", "b"])
  assert_eq(tr.rows[0], ["score", "2", "10"])
  assert_eq(tr.rows[1], ["note", "x", "y"])
}
