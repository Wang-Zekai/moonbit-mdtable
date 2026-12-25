///|
/// Column alignment declared by the GFM delimiter row
/// (`:---` left, `---:` right, `:---:` center, `---` default).
#derive(Eq, Debug)
pub enum Align {
  Default
  Left
  Center
  Right
}

///|
/// A parsed Markdown table: header cells, per-column alignment,
/// and body rows. All rows have the same number of cells as the
/// header; `parse` enforces this.
#derive(Eq, Debug)
pub struct Table {
  header : Array[String]
  aligns : Array[Align]
  rows : Array[Array[String]]
}

///|
/// Parse failure with a human-readable message including the
/// 1-based line number when applicable.
pub(all) suberror ParseError {
  ParseError(String)
}

///|
/// Number of columns, derived from the header.
pub fn Table::column_count(self : Table) -> Int32 {
  self.header.length()
}

///|
/// Number of body rows (excluding header and delimiter row).
pub fn Table::row_count(self : Table) -> Int32 {
  self.rows.length()
}

///|
fn is_space(c : Char) -> Bool {
  c == ' ' || c == '\t' || c == '\r'
}

///|
fn trim_chars(chars : Array[Char]) -> Array[Char] {
  let mut lo = 0
  let mut hi = chars.length()
  while lo < hi && is_space(chars[lo]) {
    lo += 1
  }
  while hi > lo && is_space(chars[hi - 1]) {
    hi -= 1
  }
  let out : Array[Char] = []
  for i = lo; i < hi; i = i + 1 {
    out.push(chars[i])
  }
  out
}

///|
fn chars_to_string(chars : Array[Char]) -> String {
  String::from_array(chars[:])
}

///|
/// Mask of characters that sit inside a *matched* inline code
/// span (delimiters excluded). An unmatched backtick run opens
/// nothing, so pipes after it still split cells; an escaped
/// backtick (\`) never opens a span. Inside a span a backslash
/// is literal, so the closing run is searched raw.
fn code_span_mask(chars : Array[Char]) -> Array[Bool] {
  let mask : Array[Bool] = []
  for _ in chars {
    mask.push(false)
  }
  let mut i = 0
  while i < chars.length() {
    if chars[i] == '\\' && i + 1 < chars.length() && chars[i + 1] == '`' {
      i += 2
    } else if chars[i] == '`' {
      let mut run = 0
      while i + run < chars.length() && chars[i + run] == '`' {
        run += 1
      }
      // Search for a closing run of exactly the same length.
      let mut j = i + run
      let mut close = -1
      while j < chars.length() && close < 0 {
        if chars[j] == '`' {
          let mut r = 0
          while j + r < chars.length() && chars[j + r] == '`' {
            r += 1
          }
          if r == run {
            close = j
          } else {
            j += r
          }
        } else {
          j += 1
        }
      }
      if close >= 0 {
        for k in (i + run)..<close {
          mask[k] = true
        }
        i = close + run
      } else {
        i += run
      }
    } else {
      i += 1
    }
  }
  mask
}

///|
/// Split one table row line into trimmed cells. Handles optional
/// leading/trailing pipes, escaped `\|` and `\``, and pipes
/// inside matched inline code spans (backticks).
fn split_row(line : String) -> Array[String] {
  let chars = line.to_array()
  let in_code = code_span_mask(chars)
  let cells : Array[String] = []
  let mut cur : Array[Char] = []
  let mut i = 0
  while i < chars.length() {
    let c = chars[i]
    if c == '\\' &&
      i + 1 < chars.length() &&
      (chars[i + 1] == '|' || chars[i + 1] == '`') &&
      !in_code[i] {
      cur.push(chars[i + 1])
      i += 2
    } else if c == '|' && !in_code[i] {
      cells.push(chars_to_string(trim_chars(cur)))
      cur = []
      i += 1
    } else {
      cur.push(c)
      i += 1
    }
  }
  cells.push(chars_to_string(trim_chars(cur)))
  let mut start = 0
  let mut stop = cells.length()
  if stop > 1 && cells[0] == "" {
    start = 1
  }
  if stop - start > 1 && cells[stop - 1] == "" {
    stop -= 1
  }
  let out : Array[String] = []
  for j = start; j < stop; j = j + 1 {
    out.push(cells[j])
  }
  out
}

///|
/// Parse a delimiter cell like `:---`, `---:`, `:---:`, `---`.
fn parse_delimiter(cell : String) -> Align? {
  let chars = cell.to_array()
  if chars.length() == 0 {
    return None
  }
  let left_colon = chars[0] == ':'
  let right_colon = chars[chars.length() - 1] == ':'
  let mut dashes = 0
  for idx, c in chars {
    if c == '-' {
      dashes += 1
    } else if c == ':' {
      if idx != 0 && idx != chars.length() - 1 {
        return None
      }
    } else {
      return None
    }
  }
  if dashes == 0 {
    return None
  }
  match (left_colon, right_colon) {
    (true, true) => Some(Center)
    (true, false) => Some(Left)
    (false, true) => Some(Right)
    (false, false) => Some(Default)
  }
}

///|
/// Parse GFM table text into a `Table`. First non-empty line is
/// the header, second must be a delimiter row with the same
/// number of cells. Short rows are padded with empty strings;
/// long rows raise `ParseError` with the line number.
pub fn parse(input : String) -> Table raise ParseError {
  let lines : Array[String] = []
  for part in input.split("\n") {
    lines.push(part.to_owned())
  }
  let mut idx = 0
  while idx < lines.length() && lines[idx].trim() == "" {
    idx += 1
  }
  if idx >= lines.length() {
    raise ParseError("empty input: no header row")
  }
  let header = split_row(lines[idx])
  idx += 1
  if idx >= lines.length() {
    raise ParseError("line \{idx + 1}: missing delimiter row")
  }
  let delim_cells = split_row(lines[idx])
  let aligns : Array[Align] = []
  for cell in delim_cells {
    match parse_delimiter(cell) {
      Some(a) => aligns.push(a)
      None =>
        raise ParseError("line \{idx + 1}: invalid delimiter cell \"\{cell}\"")
    }
  }
  if aligns.length() != header.length() {
    raise ParseError(
      "line \{idx + 1}: delimiter has \{aligns.length()} cells, header has \{header.length()}",
    )
  }
  idx += 1
  let rows : Array[Array[String]] = []
  while idx < lines.length() {
    if lines[idx].trim() != "" {
      let cells = split_row(lines[idx])
      if cells.length() > header.length() {
        raise ParseError(
          "line \{idx + 1}: row has \{cells.length()} cells, header has \{header.length()}",
        )
      }
      while cells.length() < header.length() {
        cells.push("")
      }
      rows.push(cells)
    }
    idx += 1
  }
  { header, aligns, rows, }
}

///|
/// Display width of a character: CJK wide/fullwidth chars count
/// as 2, everything else as 1.
pub fn char_width(c : Char) -> Int32 {
  let cp = c.to_int()
  if (cp >= 0x1100 && cp <= 0x115F) ||
    (cp >= 0x2E80 && cp <= 0x303E) ||
    (cp >= 0x3041 && cp <= 0x33FF) ||
    (cp >= 0x3400 && cp <= 0x4DBF) ||
    (cp >= 0x4E00 && cp <= 0x9FFF) ||
    (cp >= 0xA000 && cp <= 0xA4CF) ||
    (cp >= 0xAC00 && cp <= 0xD7A3) ||
    (cp >= 0xF900 && cp <= 0xFAFF) ||
    (cp >= 0xFE30 && cp <= 0xFE4F) ||
    (cp >= 0xFF00 && cp <= 0xFF60) ||
    (cp >= 0xFFE0 && cp <= 0xFFE6) ||
    (cp >= 0x20000 && cp <= 0x2FFFD) ||
    (cp >= 0x30000 && cp <= 0x3FFFD) {
    2
  } else {
    1
  }
}

///|
/// Display width of a string (sum of `char_width`).
pub fn display_width(s : String) -> Int32 {
  let mut w = 0
  for c in s {
    w += char_width(c)
  }
  w
}

///|
fn spaces(n : Int32) -> String {
  let buf = StringBuilder()
  for _ in 0..<n {
    buf.write_char(' ')
  }
  buf.to_string()
}

///|
fn pad_cell(s : String, width : Int32, align : Align) -> String {
  let gap = width - display_width(s)
  if gap <= 0 {
    return s
  }
  match align {
    Right => spaces(gap) + s
    Center => {
      let left = gap / 2
      spaces(left) + s + spaces(gap - left)
    }
    _ => s + spaces(gap)
  }
}

///|
fn delimiter_cell(width : Int32, align : Align) -> String {
  let w = if width < 3 { 3 } else { width }
  match align {
    Left => ":" + "-".repeat(w - 1)
    Right => "-".repeat(w - 1) + ":"
    Center => ":" + "-".repeat(w - 2) + ":"
    Default => "-".repeat(w)
  }
}

///|
fn render_row(
  cells : Array[String],
  widths : Array[Int32],
  aligns : Array[Align],
) -> String {
  let buf = StringBuilder()
  buf.write_string("|")
  for i, cell in cells {
    buf.write_string(" ")
    buf.write_string(pad_cell(cell, widths[i], aligns[i]))
    buf.write_string(" |")
  }
  buf.to_string()
}

///|
/// Render as aligned Markdown. Column widths follow display
/// width (CJK counts as 2). Idempotent:
/// `parse(t.render()).render() == t.render()`.
pub fn Table::render(self : Table) -> String {
  render_aligned(self, true)
}

///|
/// Parse a decimal number. Returns None for non-numeric text.
fn parse_number(s : String) -> Double? {
  let chars = s.trim().to_owned().to_array()
  if chars.length() == 0 {
    return None
  }
  let mut i = 0
  let mut sign = 1.0
  if chars[0] == '-' {
    sign = -1.0
    i = 1
  } else if chars[0] == '+' {
    i = 1
  }
  let mut value = 0.0
  let mut digits = 0
  while i < chars.length() && chars[i] >= '0' && chars[i] <= '9' {
    value = value * 10.0 + (chars[i].to_int() - '0'.to_int()).to_double()
    digits += 1
    i += 1
  }
  if i < chars.length() && chars[i] == '.' {
    i += 1
    let mut scale = 0.1
    while i < chars.length() && chars[i] >= '0' && chars[i] <= '9' {
      value += (chars[i].to_int() - '0'.to_int()).to_double() * scale
      scale /= 10.0
      digits += 1
      i += 1
    }
  }
  if digits == 0 {
    return None
  }
  if i < chars.length() && (chars[i] == 'e' || chars[i] == 'E') {
    i += 1
    let mut exp_sign = 1
    if i < chars.length() && chars[i] == '-' {
      exp_sign = -1
      i += 1
    } else if i < chars.length() && chars[i] == '+' {
      i += 1
    }
    let mut exp = 0
    let mut exp_digits = 0
    while i < chars.length() && chars[i] >= '0' && chars[i] <= '9' {
      exp = exp * 10 + (chars[i].to_int() - '0'.to_int())
      exp_digits += 1
      i += 1
    }
    if exp_digits == 0 {
      return None
    }
    let mut factor = 1.0
    for _ in 0..<exp {
      factor *= 10.0
    }
    value = if exp_sign > 0 { value * factor } else { value / factor }
  }
  if i != chars.length() {
    return None
  }
  Some(sign * value)
}

///|
/// Copy with body rows sorted by column `col` (0-based).
/// `numeric=true` compares numbers when both cells parse
/// (non-numeric sorts last); otherwise lexicographic.
/// Out-of-range `col` returns the table unchanged.
pub fn Table::sort_by(
  self : Table,
  col : Int32,
  numeric~ : Bool = false,
  descending~ : Bool = false,
) -> Table {
  if col < 0 || col >= self.header.length() {
    return self
  }
  let rows : Array[Array[String]] = []
  for row in self.rows {
    rows.push(row)
  }
  rows.sort_by(fn(a, b) {
    // Non-numeric cells always sort last in numeric mode,
    // even when descending: only the comparison between two
    // numbers (or two non-numbers) is reversed.
    if numeric {
      match (parse_number(a[col]), parse_number(b[col])) {
        (Some(x), Some(y)) => {
          let ord = if x < y { -1 } else if x > y { 1 } else { 0 }
          if descending {
            -ord
          } else {
            ord
          }
        }
        (Some(_), None) => -1
        (None, Some(_)) => 1
        (None, None) => {
          let ord = a[col].lexical_compare(b[col])
          if descending {
            -ord
          } else {
            ord
          }
        }
      }
    } else {
      let ord = a[col].lexical_compare(b[col])
      if descending {
        -ord
      } else {
        ord
      }
    }
  })
  { header: self.header, aligns: self.aligns, rows, }
}
