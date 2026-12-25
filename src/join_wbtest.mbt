///|
test "join inner and left" {
  let left = parse("| id | name |\n|---|---|\n| 1 | a |\n| 2 | b |")
  let right = parse("| id | score | name |\n|---|---:|---|\n| 1 | 9 | x |")
  match left.join(right, "id") {
    Some(joined) => {
      assert_eq(joined.header, ["id", "name", "score", "name_r"])
      assert_eq(joined.row_count(), 1)
      assert_eq(joined.rows[0], ["1", "a", "9", "x"])
    }
    None => assert_eq(1, 2)
  }
  match left.join(right, "id", kind=LeftJoin) {
    Some(joined) => {
      assert_eq(joined.row_count(), 2)
      assert_eq(joined.rows[1], ["2", "b", "", ""])
    }
    None => assert_eq(1, 2)
  }
  assert_eq(left.join(right, "nope"), None)
}

///|
test "infer types schema auto align" {
  let t = parse_csv(
    "id,score,ok,day,name,blank\n1,1.5,true,2026-12-25,模型,\n2,2.5,false,2026-12-26,基线,",
  )
  assert_eq(t.infer_type(0), Integer)
  assert_eq(t.infer_type(1), Float)
  assert_eq(t.infer_type(2), Boolean)
  assert_eq(t.infer_type(3), Date)
  assert_eq(t.infer_type(4), Text)
  assert_eq(t.infer_type(5), Empty)
  assert_eq(t.schema()[0], "id: Integer")
  let aligned = t.auto_align()
  assert_eq(aligned.aligns[0], Right)
  assert_eq(aligned.aligns[2], Center)
  assert_eq(aligned.aligns[4], Left)
  assert_eq(lower_ascii("AbC模型"), "abc模型")
  assert_eq(upper_ascii("aBc"), "ABC")
}
