///|
test "numeric aggregates" {
  let t = parse(
    "| g | v |\n|---|---:|\n| a | 2 |\n| b | 10 |\n| a | 4 |\n| c | x |",
  )
  assert_eq(t.sum(1), 16.0)
  assert_eq(t.mean(1), Some(5.333333333333333))
  assert_eq(t.min_value(1), Some(2.0))
  assert_eq(t.max_value(1), Some(10.0))
  assert_eq(t.median(1), Some(4.0))
  assert_eq(t.count_filled(1), 4)
  assert_eq(t.distinct(0), ["a", "b", "c"])
  assert_eq(t.mean(0), None)
  assert_eq(format_number(46.33), "46.33")
  assert_eq(format_number(10.0), "10")
  assert_eq(format_number(-1.5), "-1.5")
  assert_eq(format_number(0.0), "0")
}

///|
test "group_by value_counts total summarize" {
  let t = parse("| g | v |\n|---|---:|\n| a | 2 |\n| b | 10 |\n| a | 4 |")
  let grouped = t.group_by(0, 1)
  assert_eq(grouped.header, ["g", "v_sum"])
  assert_eq(grouped.rows[0], ["a", "6"])
  assert_eq(grouped.rows[1], ["b", "10"])
  assert_eq(t.group_by(0, 1, op="mean").rows[0][1], "3")
  let counts = t.value_counts(0)
  assert_eq(counts.rows[0], ["a", "2"])
  let total = t.with_total_row()
  assert_eq(total.rows[3], ["合计", "16"])
  let summary = t.summarize()
  assert_eq(summary.length(), 1)
  assert_eq(summary[0].contains("sum=16"), true)
}
