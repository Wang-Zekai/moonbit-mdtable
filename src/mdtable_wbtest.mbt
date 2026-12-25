///|
test "skeleton: table dimensions" {
  let t : Table = {
    header: ["模型", "EM"],
    aligns: [Default, Right],
    rows: [["Qwen3-4B", "44.92"], ["递归 OV", "46.33"]],
  }
  assert_eq(t.column_count(), 2)
  assert_eq(t.row_count(), 2)
}
