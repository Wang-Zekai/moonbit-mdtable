///|
/// A table found inside a larger Markdown document, together with
/// the 1-based line range it occupies (header line through the
/// last body row, inclusive).
#derive(Eq, Debug)
pub struct LocatedTable {
  table : Table
  start_line : Int32
  end_line : Int32
}

///|
/// Split a document into lines, tolerating CRLF and a trailing
/// newline. The returned array has one entry per source line.
pub fn split_lines(doc : String) -> Array[String] {
  let lines : Array[String] = []
  for part in doc.split("\n") {
    let mut s = part.to_owned()
    if s.has_suffix("\r") {
      let chars = s.to_array()
      let kept : Array[Char] = []
      let keep = chars.length() - 1
      for i in 0..<keep {
        kept.push(chars[i])
      }
      s = chars_to_string(kept)
    }
    lines.push(s)
  }
  lines
}

///|
/// True when `line` is a GFM delimiter row: every cell is dashes
/// with optional alignment colons, and there is at least one cell.
pub fn is_delimiter_row(line : String) -> Bool {
  if line.trim() == "" {
    return false
  }
  let cells = split_row(line)
  if cells.length() == 0 {
    return false
  }
  for cell in cells {
    match parse_delimiter(cell) {
      Some(_) => ()
      None => return false
    }
  }
  true
}

///|
/// True when `line` could be a table header or body row: it
/// contains at least one unescaped pipe outside code spans.
pub fn has_table_pipe(line : String) -> Bool {
  let chars = line.to_array()
  let mut code_run = 0
  let mut i = 0
  while i < chars.length() {
    let c = chars[i]
    if c == '\\' && i + 1 < chars.length() && chars[i + 1] == '|' {
      i += 2
    } else if c == '`' {
      let mut run = 0
      while i < chars.length() && chars[i] == '`' {
        run += 1
        i += 1
      }
      if code_run == 0 {
        code_run = run
      } else if run == code_run {
        code_run = 0
      }
    } else if c == '|' && code_run == 0 {
      return true
    } else {
      i += 1
    }
  }
  false
}

///|
/// Parse without raising: `None` on any `ParseError`.
pub fn try_parse(input : String) -> Table? {
  try parse(input) catch {
    _ => None
  } noraise {
    t => Some(t)
  }
}

///|
/// Extract every GFM table from a Markdown document.
///
/// A table starts at a line containing a pipe whose next line is
/// a delimiter row with the same number of cells; body rows are
/// the following non-empty lines that contain a pipe. Tables
/// inside fenced code blocks (``` or ~~~) are ignored, matching
/// how a Markdown renderer would treat them.
pub fn extract_tables(doc : String) -> Array[LocatedTable] {
  let lines = split_lines(doc)
  let found : Array[LocatedTable] = []
  let mut in_fence = false
  let mut fence_marker = ""
  let mut i = 0
  while i < lines.length() {
    let trimmed = lines[i].trim().to_owned()
    let fence = fence_prefix(trimmed)
    if fence != "" {
      if !in_fence {
        in_fence = true
        fence_marker = fence
      } else if fence == fence_marker {
        in_fence = false
        fence_marker = ""
      }
      i += 1
      continue
    }
    if in_fence {
      i += 1
      continue
    }
    let is_start = i + 1 < lines.length() &&
      has_table_pipe(lines[i]) &&
      is_delimiter_row(lines[i + 1]) &&
      split_row(lines[i]).length() == split_row(lines[i + 1]).length()
    if !is_start {
      i += 1
      continue
    }
    let start = i
    let block : Array[String] = [lines[i], lines[i + 1]]
    i += 2
    while i < lines.length() &&
          lines[i].trim() != "" &&
          has_table_pipe(lines[i]) &&
          !is_delimiter_row(lines[i]) {
      block.push(lines[i])
      i += 1
    }
    match try_parse(join_lines(block)) {
      Some(table) => found.push({ table, start_line: start + 1, end_line: i, })
      None => ()
    }
  }
  found
}

///|
/// The fence marker (``` or ~~~) a trimmed line opens/closes
/// with, or "" when the line is not a fence.
fn fence_prefix(trimmed : String) -> String {
  if trimmed.has_prefix("```") {
    "```"
  } else if trimmed.has_prefix("~~~") {
    "~~~"
  } else {
    ""
  }
}

///|
fn join_lines(lines : Array[String]) -> String {
  let buf = StringBuilder()
  for idx, line in lines {
    if idx > 0 {
      buf.write_string("\n")
    }
    buf.write_string(line)
  }
  buf.to_string()
}

///|
/// Replace the `index`-th table (0-based, in document order) in
/// `doc` with `replacement` rendered as Markdown, leaving all
/// other text untouched. Returns the document unchanged when
/// `index` is out of range. This is the write-back half of
/// `extract_tables`: extract, transform, splice back.
pub fn replace_table(
  doc : String,
  index : Int32,
  replacement : Table,
) -> String {
  let tables = extract_tables(doc)
  if index < 0 || index >= tables.length() {
    return doc
  }
  let target = tables[index]
  let lines = split_lines(doc)
  let out : Array[String] = []
  let before = target.start_line - 1
  for i in 0..<before {
    out.push(lines[i])
  }
  for line in split_lines(replacement.render()) {
    out.push(line)
  }
  for i in target.end_line..<lines.length() {
    out.push(lines[i])
  }
  join_lines(out)
}

///|
/// Number of tables in a document (see `extract_tables`).
pub fn count_tables(doc : String) -> Int32 {
  extract_tables(doc).length()
}
