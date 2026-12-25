///|
test "csv parse with quoting" {
  let t = parse_csv("name,note\n\"a,b\",\"say \"\"hi\"\"\"\nc,plain\n")
  assert_eq(t.header, ["name", "note"])
  assert_eq(t.rows[0], ["a,b", "say \"hi\""])
  assert_eq(t.rows[1], ["c", "plain"])
  let multi = parse_csv("a,b\n\"line1\nline2\",2")
  assert_eq(multi.rows[0][0], "line1\nline2")
}

///|
test "csv tsv roundtrip and sniff" {
  let t = parse("| name | note |\n|---|---|\n| a | x,y |")
  let csv = t.render_csv()
  assert_eq(csv.contains("\"x,y\""), true)
  assert_eq(parse_csv(csv).rows[0][1], "x,y")
  let tsv = parse_tsv("a\tb\n1\t2")
  assert_eq(tsv.rows[0], ["1", "2"])
  assert_eq(tsv.render_tsv(), "a\tb\n1\t2")
  assert_eq(sniff_separator("a\tb"), '\t')
  assert_eq(sniff_separator("a;b"), ';')
  assert_eq(parse_delimited_auto("a;b\n1;2").rows[0][1], "2")
  let mut failed = 0
  ignore(parse_csv("a\n\"unterminated")) catch {
    ParseError(_) => failed += 1
  }
  assert_eq(failed, 1)
}
