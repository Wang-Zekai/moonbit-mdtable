///|
test "filter where head tail" {
  let t = parse(
    "| name | score |\n|---|---:|\n| a | 2 |\n| b | 10 |\n| c | 2 |",
  )
  assert_eq(t.where_eq(1, "2").row_count(), 2)
  assert_eq(t.where_contains(0, "b").rows[0][0], "b")
  assert_eq(t.where_at_least(1, 5.0).row_count(), 1)
  assert_eq(t.head(2).rows[1][0], "b")
  assert_eq(t.tail(1).rows[0][0], "c")
  assert_eq(t.filter_rows(fn(r) { r[0] != "a" }).row_count(), 2)
}

///|
test "append insert delete dedupe fill" {
  let t = parse("| a | b |\n|---|---|\n| x | 1 |\n| x | 1 |\n|  |  |")
  assert_eq(t.dedupe().row_count(), 2)
  assert_eq(t.drop_empty_rows().row_count(), 2)
  assert_eq(t.append_row(["y"]).rows[3], ["y", ""])
  assert_eq(t.insert_row(0, ["z", "9", "extra"]).rows[0], ["z", "9"])
  assert_eq(t.delete_row(0).row_count(), 2)
  assert_eq(t.fill_empty("-").rows[2], ["-", "-"])
  let filled = parse("| g | v |\n|---|---|\n| A | 1 |\n|  | 2 |").fill_down(0)
  assert_eq(filled.rows[1][0], "A")
}

///|
test "sort_by_keys concat make_table" {
  let t = parse("| g | v |\n|---|---:|\n| b | 2 |\n| a | 10 |\n| a | 2 |")
  let sorted = t.sort_by_keys([(0, false, false), (1, true, false)])
  assert_eq(sorted.rows[0], ["a", "2"])
  assert_eq(sorted.rows[1], ["a", "10"])
  assert_eq(sorted.rows[2], ["b", "2"])
  assert_eq(t.reverse_rows().rows[0][0], "a")
  match t.concat(parse("| g | v |\n|---|---|\n| c | 3 |")) {
    Some(joined) => assert_eq(joined.row_count(), 4)
    None => assert_eq(1, 2)
  }
  assert_eq(t.concat(parse("| x |\n|---|\n| 1 |")), None)
  let made = make_table(["a", "b"], [["1"]], aligns=[Left])
  assert_eq(made.rows[0], ["1", ""])
  assert_eq(made.aligns[1], Default)
  assert_eq(made.trim_cells().header[0], "a")
}

///|
test "sort_by_keys descending keeps non-numeric last" {
  let t = parse("| n |\n|---|\n| x |\n| 3 |\n| 10 |")
  let desc = t.sort_by_keys([(0, true, true)])
  assert_eq(desc.rows[0][0], "10")
  assert_eq(desc.rows[1][0], "3")
  assert_eq(desc.rows[2][0], "x")
}
