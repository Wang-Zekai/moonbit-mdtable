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

///|
test "csv empty records are kept" {
  // Blank line in the middle and a trailing blank record.
  let t = parse_csv("a,b\n1,2\n\n3,4\n")
  assert_eq(t.rows.length(), 3)
  assert_eq(t.rows[1], ["", ""])
  assert_eq(t.rows[2], ["3", "4"])
  let t2 = parse_csv("a,b\n1,2\n\n")
  assert_eq(t2.rows.length(), 2)
  assert_eq(t2.rows[1], ["", ""])
  // A single final newline adds no record.
  assert_eq(parse_csv("a,b\n1,2\n").rows.length(), 1)
  assert_eq(parse_delimited("a\n\n", ',').length(), 2)
}

///|
test "csv long rows raise instead of truncating" {
  let mut failed = 0
  ignore(parse_csv("a,b\n1,2,3")) catch {
    ParseError(_) => failed += 1
  }
  ignore(parse_tsv("a\tb\n1\t2\t3")) catch {
    ParseError(_) => failed += 1
  }
  ignore(parse_delimited_auto("a;b\n1;2;3")) catch {
    ParseError(_) => failed += 1
  }
  assert_eq(failed, 3)
  // Short rows still pad.
  assert_eq(parse_csv("a,b\n1").rows[0], ["1", ""])
}
