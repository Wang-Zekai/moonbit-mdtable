///|
/// Severity of a `Diagnostic`.
#derive(Eq, Debug)
pub enum Severity {
  Error
  Warning
  Info
}

///|
/// One problem found in table text or a parsed table.
/// `line`/`column` are 1-based; 0 means "not applicable".
#derive(Eq, Debug)
pub struct Diagnostic {
  severity : Severity
  line : Int32
  column : Int32
  message : String
}

///|
fn diag(
  severity : Severity,
  line : Int32,
  column : Int32,
  message : String,
) -> Diagnostic {
  { severity, line, column, message, }
}

///|
/// Human-readable one-line form, e.g. `error line 3, column 2: ...`.
pub fn Diagnostic::to_string(self : Diagnostic) -> String {
  let level = match self.severity {
    Error => "error"
    Warning => "warning"
    Info => "info"
  }
  if self.line > 0 && self.column > 0 {
    "\{level} line \{self.line}, column \{self.column}: \{self.message}"
  } else if self.line > 0 {
    "\{level} line \{self.line}: \{self.message}"
  } else {
    "\{level}: \{self.message}"
  }
}

///|
/// Diagnose raw table text without throwing: reports every
/// structural problem found, not just the first. Checks the
/// header/delimiter shape, ragged rows, empty and duplicate
/// headers, and unclosed code spans.
pub fn diagnose(input : String) -> Array[Diagnostic] {
  let out : Array[Diagnostic] = []
  let lines = split_lines(input)
  let mut idx = 0
  while idx < lines.length() && lines[idx].trim() == "" {
    idx += 1
  }
  if idx >= lines.length() {
    out.push(diag(Error, 0, 0, "empty input: no header row"))
    return out
  }
  let header = split_row(lines[idx])
  check_header(header, idx + 1, out)
  check_code_spans(lines[idx], idx + 1, out)
  idx += 1
  if idx >= lines.length() {
    out.push(diag(Error, idx + 1, 0, "missing delimiter row"))
    return out
  }
  let delim = split_row(lines[idx])
  for j, cell in delim {
    match parse_delimiter(cell) {
      Some(_) => ()
      None =>
        out.push(
          diag(
            Error,
            idx + 1,
            j + 1,
            "invalid delimiter cell \"\{cell}\" (expected ---, :---, ---: or :---:)",
          ),
        )
    }
  }
  if delim.length() != header.length() {
    out.push(
      diag(
        Error,
        idx + 1,
        0,
        "delimiter has \{delim.length()} cells, header has \{header.length()}",
      ),
    )
  }
  idx += 1
  while idx < lines.length() {
    if lines[idx].trim() != "" {
      let cells = split_row(lines[idx])
      if cells.length() > header.length() {
        out.push(
          diag(
            Error,
            idx + 1,
            header.length() + 1,
            "row has \{cells.length()} cells, header has \{header.length()} (extra cells would be dropped by renderers)",
          ),
        )
      } else if cells.length() < header.length() {
        out.push(
          diag(
            Warning,
            idx + 1,
            cells.length() + 1,
            "row has \{cells.length()} cells, header has \{header.length()} (missing cells render empty)",
          ),
        )
      }
      check_code_spans(lines[idx], idx + 1, out)
    }
    idx += 1
  }
  out
}

///|
fn check_header(
  header : Array[String],
  line : Int32,
  out : Array[Diagnostic],
) -> Unit {
  for j, h in header {
    if h.trim() == "" {
      out.push(diag(Warning, line, j + 1, "empty header cell"))
    }
    for k in 0..<j {
      if header[k].trim().to_owned() == h.trim().to_owned() && h.trim() != "" {
        out.push(
          diag(
            Warning,
            line,
            j + 1,
            "duplicate header \"\{h}\" (first at column \{k + 1})",
          ),
        )
      }
    }
  }
}

///|
fn check_code_spans(
  line_text : String,
  line : Int32,
  out : Array[Diagnostic],
) -> Unit {
  let chars = line_text.to_array()
  let mut code_run = 0
  let mut i = 0
  while i < chars.length() {
    if chars[i] == '`' {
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
    } else {
      i += 1
    }
  }
  if code_run != 0 {
    out.push(
      diag(
        Warning,
        line,
        0,
        "unclosed code span (backtick run of \{code_run}); pipes after it are treated as literal",
      ),
    )
  }
}

///|
/// Diagnose a parsed table: empty/duplicate headers, empty
/// cells, and columns that mix numeric and non-numeric values.
pub fn Table::validate(self : Table) -> Array[Diagnostic] {
  let out : Array[Diagnostic] = []
  check_header(self.header, 1, out)
  for r, row in self.rows {
    for c, cell in row {
      if cell.trim() == "" {
        out.push(
          diag(Info, r + 3, c + 1, "empty cell in column \"\{self.header[c]}\""),
        )
      }
    }
  }
  for c in 0..<self.header.length() {
    let mut numeric = 0
    let mut other = 0
    for row in self.rows {
      if row[c].trim() != "" {
        match parse_number(row[c]) {
          Some(_) => numeric += 1
          None => other += 1
        }
      }
    }
    if numeric > 0 && other > 0 {
      out.push(
        diag(
          Info,
          0,
          c + 1,
          "column \"\{self.header[c]}\" mixes \{numeric} numeric and \{other} non-numeric values",
        ),
      )
    }
  }
  out
}

///|
/// True when diagnostics contain at least one error.
pub fn has_errors(diags : Array[Diagnostic]) -> Bool {
  for d in diags {
    if d.severity == Error {
      return true
    }
  }
  false
}

///|
/// Render diagnostics as plain text, one per line; empty
/// string when there is nothing to report.
pub fn format_diagnostics(diags : Array[Diagnostic]) -> String {
  let lines : Array[String] = []
  for d in diags {
    lines.push(d.to_string())
  }
  join_lines(lines)
}
