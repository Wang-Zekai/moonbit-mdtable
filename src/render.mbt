///|
/// How a table is rendered back to text.
///
/// - `Pretty`: aligned columns, outer pipes (the `render` default)
/// - `Compact`: minimal spaces, still valid GFM, small diffs
/// - `NoOuterPipes`: aligned, but no leading/trailing pipe
/// - `Ascii`: `+---+` grid for terminals and plain-text reports
/// - `Html`: `<table>` markup with alignment styles
/// - `Json`: array of objects keyed by header names
#derive(Eq, Debug)
pub enum RenderStyle {
  Pretty
  Compact
  NoOuterPipes
  Ascii
  Html
  Json
}

///|
/// Escape a cell for Markdown output: pipes become `\|` unless
/// they already sit inside a code span, and newlines become
/// `<br>` (GFM tables cannot contain literal line breaks).
pub fn escape_cell(cell : String) -> String {
  let chars = cell.to_array()
  let buf = StringBuilder()
  let mut code_run = 0
  let mut i = 0
  while i < chars.length() {
    let c = chars[i]
    if c == '\n' {
      buf.write_string("<br>")
      i += 1
    } else if c == '`' {
      let mut run = 0
      while i < chars.length() && chars[i] == '`' {
        buf.write_char('`')
        run += 1
        i += 1
      }
      if code_run == 0 {
        code_run = run
      } else if run == code_run {
        code_run = 0
      }
    } else if c == '|' && code_run == 0 {
      buf.write_string("\\|")
      i += 1
    } else {
      buf.write_char(c)
      i += 1
    }
  }
  buf.to_string()
}

///|
/// Column display widths for aligned rendering: the widest
/// escaped cell in each column, at least 3 (delimiter minimum).
pub fn Table::column_widths(self : Table) -> Array[Int32] {
  let widths : Array[Int32] = []
  for i in 0..<self.header.length() {
    let mut w = display_width(escape_cell(self.header[i]))
    if w < 3 {
      w = 3
    }
    for row in self.rows {
      let cw = display_width(escape_cell(row[i]))
      if cw > w {
        w = cw
      }
    }
    widths.push(w)
  }
  widths
}

///|
fn render_aligned(self : Table, outer : Bool) -> String {
  let widths = self.column_widths()
  let lines : Array[String] = []
  lines.push(aligned_row(self.header, widths, self.aligns, outer))
  let delim : Array[String] = []
  for i in 0..<self.header.length() {
    delim.push(delimiter_cell(widths[i], self.aligns[i]))
  }
  lines.push(aligned_row(delim, widths, self.aligns, outer))
  for row in self.rows {
    lines.push(aligned_row(row, widths, self.aligns, outer))
  }
  join_lines(lines)
}

///|
fn aligned_row(
  cells : Array[String],
  widths : Array[Int32],
  aligns : Array[Align],
  outer : Bool,
) -> String {
  let buf = StringBuilder()
  if outer {
    buf.write_string("|")
  }
  for i, cell in cells {
    if i > 0 || outer {
      buf.write_string(" ")
    }
    buf.write_string(pad_cell(escape_cell(cell), widths[i], aligns[i]))
    buf.write_string(" |")
  }
  let s = buf.to_string()
  if outer {
    s
  } else {
    // Drop the trailing pipe added after the last cell.
    let chars = s.to_array()
    let kept : Array[Char] = []
    let keep = chars.length() - 1
    for i in 0..<keep {
      kept.push(chars[i])
    }
    chars_to_string(kept).trim().to_owned()
  }
}

///|
fn render_compact(self : Table) -> String {
  let lines : Array[String] = []
  lines.push(compact_row(self.header))
  let delim : Array[String] = []
  for align in self.aligns {
    delim.push(
      match align {
        Left => ":--"
        Right => "--:"
        Center => ":-:"
        Default => "---"
      },
    )
  }
  lines.push(compact_row(delim))
  for row in self.rows {
    lines.push(compact_row(row))
  }
  join_lines(lines)
}

///|
fn compact_row(cells : Array[String]) -> String {
  let buf = StringBuilder()
  buf.write_string("|")
  for cell in cells {
    buf.write_string(" ")
    buf.write_string(escape_cell(cell))
    buf.write_string(" |")
  }
  buf.to_string()
}

///|
fn render_ascii(self : Table) -> String {
  let widths = self.column_widths()
  let border = ascii_border(widths)
  let lines : Array[String] = [border]
  lines.push(ascii_row(self.header, widths, self.aligns))
  lines.push(border)
  for row in self.rows {
    lines.push(ascii_row(row, widths, self.aligns))
  }
  lines.push(border)
  join_lines(lines)
}

///|
fn ascii_border(widths : Array[Int32]) -> String {
  let buf = StringBuilder()
  buf.write_string("+")
  for w in widths {
    buf.write_string("-".repeat(w + 2))
    buf.write_string("+")
  }
  buf.to_string()
}

///|
fn ascii_row(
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
/// Escape text for HTML content.
pub fn escape_html(s : String) -> String {
  let buf = StringBuilder()
  for c in s {
    match c {
      '&' => buf.write_string("&amp;")
      '<' => buf.write_string("&lt;")
      '>' => buf.write_string("&gt;")
      '"' => buf.write_string("&quot;")
      _ => buf.write_char(c)
    }
  }
  buf.to_string()
}

///|
fn align_attr(align : Align) -> String {
  match align {
    Left => " style=\"text-align:left\""
    Right => " style=\"text-align:right\""
    Center => " style=\"text-align:center\""
    Default => ""
  }
}

///|
fn render_html(self : Table) -> String {
  let lines : Array[String] = ["<table>", "<thead>", "<tr>"]
  for i, cell in self.header {
    lines.push("<th\{align_attr(self.aligns[i])}>\{escape_html(cell)}</th>")
  }
  lines.push("</tr>")
  lines.push("</thead>")
  lines.push("<tbody>")
  for row in self.rows {
    lines.push("<tr>")
    for i, cell in row {
      lines.push("<td\{align_attr(self.aligns[i])}>\{escape_html(cell)}</td>")
    }
    lines.push("</tr>")
  }
  lines.push("</tbody>")
  lines.push("</table>")
  join_lines(lines)
}

///|
/// Escape a string as a JSON string literal (including quotes).
pub fn escape_json(s : String) -> String {
  let buf = StringBuilder()
  buf.write_char('"')
  for c in s {
    match c {
      '"' => buf.write_string("\\\"")
      '\\' => buf.write_string("\\\\")
      '\n' => buf.write_string("\\n")
      '\r' => buf.write_string("\\r")
      '\t' => buf.write_string("\\t")
      _ =>
        if c.to_int() < 0x20 {
          buf.write_string("\\u00")
          buf.write_string(hex2(c.to_int()))
        } else {
          buf.write_char(c)
        }
    }
  }
  buf.write_char('"')
  buf.to_string()
}

///|
fn hex2(n : Int32) -> String {
  let digits = "0123456789abcdef".to_array()
  chars_to_string([digits[n / 16], digits[n % 16]])
}

///|
fn render_json(self : Table) -> String {
  let lines : Array[String] = ["["]
  for r, row in self.rows {
    let fields : Array[String] = []
    for i, cell in row {
      fields.push("    \{escape_json(self.header[i])}: \{escape_json(cell)}")
    }
    let comma = if r + 1 < self.rows.length() { "," } else { "" }
    lines.push("  {")
    lines.push(join_with(fields, ",\n"))
    lines.push("  }" + comma)
  }
  lines.push("]")
  join_lines(lines)
}

///|
fn join_with(parts : Array[String], sep : String) -> String {
  let buf = StringBuilder()
  for i, part in parts {
    if i > 0 {
      buf.write_string(sep)
    }
    buf.write_string(part)
  }
  buf.to_string()
}

///|
/// Render in the chosen style. `Pretty` matches `render`.
pub fn Table::render_as(self : Table, style : RenderStyle) -> String {
  match style {
    Pretty => render_aligned(self, true)
    Compact => render_compact(self)
    NoOuterPipes => render_aligned(self, false)
    Ascii => render_ascii(self)
    Html => render_html(self)
    Json => render_json(self)
  }
}
