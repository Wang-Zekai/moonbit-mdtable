///|
/// Parse delimited text (CSV/TSV/any single-char separator)
/// into rows of fields, following RFC 4180 quoting: a field
/// wrapped in double quotes may contain the separator, newlines,
/// and `""` for a literal quote. Raises `ParseError` on an
/// unterminated quoted field.
pub fn parse_delimited(
  input : String,
  separator : Char,
) -> Array[Array[String]] raise ParseError {
  let chars = input.to_array()
  let rows : Array[Array[String]] = []
  let mut row : Array[String] = []
  let mut field : Array[Char] = []
  let mut in_quotes = false
  let mut field_started = false
  let mut i = 0
  while i < chars.length() {
    let c = chars[i]
    if in_quotes {
      if c == '"' {
        if i + 1 < chars.length() && chars[i + 1] == '"' {
          field.push('"')
          i += 2
        } else {
          in_quotes = false
          i += 1
        }
      } else {
        field.push(c)
        i += 1
      }
    } else if c == '"' && field.length() == 0 && !field_started {
      in_quotes = true
      field_started = true
      i += 1
    } else if c == separator {
      row.push(chars_to_string(field))
      field = []
      field_started = false
      i += 1
    } else if c == '\n' || c == '\r' {
      if c == '\r' && i + 1 < chars.length() && chars[i + 1] == '\n' {
        i += 1
      }
      row.push(chars_to_string(field))
      field = []
      field_started = false
      rows.push(row)
      row = []
      i += 1
    } else {
      field.push(c)
      field_started = true
      i += 1
    }
  }
  if in_quotes {
    raise ParseError("unterminated quoted field in delimited input")
  }
  if field_started || field.length() > 0 || row.length() > 0 {
    row.push(chars_to_string(field))
    rows.push(row)
  }
  // Drop a single trailing empty row from a final newline.
  if rows.length() > 0 {
    let last = rows[rows.length() - 1]
    if last.length() == 1 && last[0] == "" && input.has_suffix("\n") {
      let kept : Array[Array[String]] = []
      let keep = rows.length() - 1
      for j in 0..<keep {
        kept.push(rows[j])
      }
      return kept
    }
  }
  rows
}

///|
/// Rows to a `Table`: first row is the header. Short rows are
/// padded, long rows truncated. Empty input raises.
fn rows_to_table(
  rows : Array[Array[String]],
  what : String,
) -> Table raise ParseError {
  if rows.length() == 0 {
    raise ParseError("empty \{what} input: no header row")
  }
  let body : Array[Array[String]] = []
  for i in 1..<rows.length() {
    body.push(rows[i])
  }
  make_table(rows[0], body)
}

///|
/// Parse CSV text into a table (first row = header).
pub fn parse_csv(input : String) -> Table raise ParseError {
  rows_to_table(parse_delimited(input, ','), "CSV")
}

///|
/// Parse TSV text into a table (first row = header).
pub fn parse_tsv(input : String) -> Table raise ParseError {
  rows_to_table(parse_delimited(input, '\t'), "TSV")
}

///|
/// Quote one field for delimited output when it contains the
/// separator, a quote, or a newline.
fn quote_field(field : String, separator : Char) -> String {
  let mut needs = false
  for c in field {
    if c == separator || c == '"' || c == '\n' || c == '\r' {
      needs = true
    }
  }
  if !needs {
    return field
  }
  let buf = StringBuilder()
  buf.write_char('"')
  for c in field {
    if c == '"' {
      buf.write_string("\"\"")
    } else {
      buf.write_char(c)
    }
  }
  buf.write_char('"')
  buf.to_string()
}

///|
/// Render as delimited text with the given separator. Header
/// first, one row per line, RFC 4180 quoting.
pub fn Table::render_delimited(self : Table, separator : Char) -> String {
  let sep = chars_to_string([separator])
  let lines : Array[String] = []
  let header_fields : Array[String] = []
  for h in self.header {
    header_fields.push(quote_field(h, separator))
  }
  lines.push(join_with(header_fields, sep))
  for row in self.rows {
    let fields : Array[String] = []
    for cell in row {
      fields.push(quote_field(cell, separator))
    }
    lines.push(join_with(fields, sep))
  }
  join_lines(lines)
}

///|
/// Render as CSV.
pub fn Table::render_csv(self : Table) -> String {
  self.render_delimited(',')
}

///|
/// Render as TSV. Tabs and newlines inside cells are replaced
/// with spaces, since TSV has no standard quoting.
pub fn Table::render_tsv(self : Table) -> String {
  let clean = self.map_all_cells(fn(cell) {
    let buf = StringBuilder()
    for c in cell {
      if c == '\t' || c == '\n' || c == '\r' {
        buf.write_char(' ')
      } else {
        buf.write_char(c)
      }
    }
    buf.to_string()
  })
  clean.render_delimited('\t')
}

///|
/// Replace every body cell with `f(cell)` (header untouched).
pub fn Table::map_all_cells(self : Table, f : (String) -> String) -> Table {
  let rows : Array[Array[String]] = []
  for row in self.rows {
    let cells : Array[String] = []
    for cell in row {
      cells.push(f(cell))
    }
    rows.push(cells)
  }
  { header: self.header, aligns: self.aligns, rows, }
}

///|
/// Sniff the separator of delimited text from its first line:
/// tab wins over comma, comma over semicolon; defaults to comma.
pub fn sniff_separator(input : String) -> Char {
  let lines = split_lines(input)
  if lines.length() == 0 {
    return ','
  }
  let first = lines[0]
  if first.contains("\t") {
    '\t'
  } else if first.contains(",") {
    ','
  } else if first.contains(";") {
    ';'
  } else {
    ','
  }
}

///|
/// Parse delimited text with an auto-sniffed separator.
pub fn parse_delimited_auto(input : String) -> Table raise ParseError {
  rows_to_table(parse_delimited(input, sniff_separator(input)), "delimited")
}
