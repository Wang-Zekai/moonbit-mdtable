///|
test "text width zero width and emoji" {
  assert_eq(text_width("abc"), 3)
  assert_eq(text_width("模型"), 4)
  assert_eq(text_width("e\u{301}"), 1)
  assert_eq(is_zero_width('\u{200d}'), true)
  assert_eq(is_emoji('😀'), true)
  assert_eq(text_width("😀x"), 3)
}

///|
test "truncate and wrap by display width" {
  assert_eq(truncate_width("递归 OV 模型", 5), "递归…")
  assert_eq(truncate_width("abc", 5), "abc")
  assert_eq(truncate_width("abcdef", 4), "abc…")
  let lines = wrap_width("the quick brown fox", 9)
  assert_eq(lines, ["the quick", "brown fox"])
  let cjk = wrap_width("递归信用分配多跳检索", 6)
  assert_eq(cjk.length(), 4)
  assert_eq(cjk[0], "递归信")
}

///|
test "strip inline markdown" {
  assert_eq(strip_inline("**bold** and `code`"), "bold and code")
  assert_eq(strip_inline("[链接](https://example.com)"), "链接")
  assert_eq(strip_inline("![图](a.png) ~~gone~~"), "图 gone")
  assert_eq(strip_inline("a<br>b"), "a b")
  let t = parse("| **模型** |\n|---|\n| `Qwen` |").plain_text()
  assert_eq(t.header[0], "模型")
  assert_eq(t.rows[0][0], "Qwen")
}
