///|
/// Keep rows for which `pred(row)` is true.
pub fn Table::filter_rows(
  self : Table,
  pred : (Array[String]) -> Bool,
) -> Table {
  let rows : Array[Array[String]] = []
  for row in self.rows {
    if pred(row) {
      rows.push(row)
    }
  }
  { header: self.header, aligns: self.aligns, rows, }
}

///|
/// Keep rows whose column `col` equals `value` (trimmed compare).
pub fn Table::where_eq(self : Table, col : Int32, value : String) -> Table {
  self.filter_rows(fn(row) {
    col >= 0 &&
    col < row.length() &&
    row[col].trim().to_owned() == value.trim().to_owned()
  })
}

///|
/// Keep rows whose column `col` contains `needle`.
pub fn Table::where_contains(
  self : Table,
  col : Int32,
  needle : String,
) -> Table {
  self.filter_rows(fn(row) {
    col >= 0 && col < row.length() && row[col].contains(needle)
  })
}

///|
/// Keep rows whose numeric column `col` is at least `min`
/// (non-numeric cells are dropped).
pub fn Table::where_at_least(self : Table, col : Int32, min : Double) -> Table {
  self.filter_rows(fn(row) {
    if col < 0 || col >= row.length() {
      false
    } else {
      match parse_number(row[col]) {
        Some(v) => v >= min
        None => false
      }
    }
  })
}

///|
/// First `n` body rows.
pub fn Table::head(self : Table, n : Int32) -> Table {
  let rows : Array[Array[String]] = []
  for i, row in self.rows {
    if i < n {
      rows.push(row)
    }
  }
  { header: self.header, aligns: self.aligns, rows, }
}

///|
/// Last `n` body rows.
pub fn Table::tail(self : Table, n : Int32) -> Table {
  let rows : Array[Array[String]] = []
  let start = self.rows.length() - n
  for i, row in self.rows {
    if i >= start {
      rows.push(row)
    }
  }
  { header: self.header, aligns: self.aligns, rows, }
}

///|
/// Append a body row, padding/truncating to the column count.
pub fn Table::append_row(self : Table, cells : Array[String]) -> Table {
  let rows = copy_rows(self.rows)
  rows.push(normalize_row(cells, self.header.length()))
  { header: self.header, aligns: self.aligns, rows, }
}

///|
/// Insert a body row at `at` (clamped), normalized like
/// `append_row`.
pub fn Table::insert_row(
  self : Table,
  at : Int32,
  cells : Array[String],
) -> Table {
  let pos = clamp(at, 0, self.rows.length())
  let rows : Array[Array[String]] = []
  for i, row in self.rows {
    if i == pos {
      rows.push(normalize_row(cells, self.header.length()))
    }
    rows.push(row)
  }
  if pos == self.rows.length() {
    rows.push(normalize_row(cells, self.header.length()))
  }
  { header: self.header, aligns: self.aligns, rows, }
}

///|
fn normalize_row(cells : Array[String], width : Int32) -> Array[String] {
  let out : Array[String] = []
  for i in 0..<width {
    out.push(if i < cells.length() { cells[i] } else { "" })
  }
  out
}

///|
/// Delete body row `at` (no-op when out of range).
pub fn Table::delete_row(self : Table, at : Int32) -> Table {
  let rows : Array[Array[String]] = []
  for i, row in self.rows {
    if i != at {
      rows.push(row)
    }
  }
  { header: self.header, aligns: self.aligns, rows, }
}

///|
/// Remove duplicate body rows, keeping first occurrences.
pub fn Table::dedupe(self : Table) -> Table {
  let rows : Array[Array[String]] = []
  for row in self.rows {
    if !rows.contains(row) {
      rows.push(row)
    }
  }
  { header: self.header, aligns: self.aligns, rows, }
}

///|
/// Remove rows that are empty in every cell.
pub fn Table::drop_empty_rows(self : Table) -> Table {
  self.filter_rows(fn(row) {
    let mut any = false
    for cell in row {
      if cell.trim() != "" {
        any = true
      }
    }
    any
  })
}

///|
/// Fill empty cells in column `col` with the last non-empty
/// value above them (spreadsheet-style forward fill).
pub fn Table::fill_down(self : Table, col : Int32) -> Table {
  if col < 0 || col >= self.header.length() {
    return self
  }
  let rows = copy_rows(self.rows)
  let mut last = ""
  for row in rows {
    if row[col].trim() == "" {
      row[col] = last
    } else {
      last = row[col]
    }
  }
  { header: self.header, aligns: self.aligns, rows, }
}

///|
/// Replace every empty cell with `value`.
pub fn Table::fill_empty(self : Table, value : String) -> Table {
  let rows : Array[Array[String]] = []
  for row in self.rows {
    let cells : Array[String] = []
    for cell in row {
      cells.push(if cell.trim() == "" { value } else { cell })
    }
    rows.push(cells)
  }
  { header: self.header, aligns: self.aligns, rows, }
}

///|
/// Trim whitespace from every header and cell.
pub fn Table::trim_cells(self : Table) -> Table {
  let header : Array[String] = []
  for h in self.header {
    header.push(h.trim().to_owned())
  }
  let rows : Array[Array[String]] = []
  for row in self.rows {
    let cells : Array[String] = []
    for cell in row {
      cells.push(cell.trim().to_owned())
    }
    rows.push(cells)
  }
  { header, aligns: self.aligns, rows, }
}

///|
/// Reverse body row order.
pub fn Table::reverse_rows(self : Table) -> Table {
  let rows : Array[Array[String]] = []
  let mut i = self.rows.length() - 1
  while i >= 0 {
    rows.push(self.rows[i])
    i -= 1
  }
  { header: self.header, aligns: self.aligns, rows, }
}

///|
/// Sort by several columns in priority order. Each key is
/// `(column, numeric, descending)`. Stable for equal keys in
/// the sense that later keys only break ties.
pub fn Table::sort_by_keys(
  self : Table,
  keys : Array[(Int32, Bool, Bool)],
) -> Table {
  let rows = copy_rows(self.rows)
  rows.sort_by(fn(a, b) {
    let mut ord = 0
    for key in keys {
      if ord == 0 {
        let (col, numeric, descending) = key
        if col >= 0 && col < a.length() {
          ord = compare_cells(a[col], b[col], numeric, descending)
        }
      }
    }
    ord
  })
  { header: self.header, aligns: self.aligns, rows, }
}

///|
fn compare_cells(
  a : String,
  b : String,
  numeric : Bool,
  descending : Bool,
) -> Int32 {
  // Non-numeric cells stay last in numeric mode even when
  // descending; only like-for-like comparisons reverse.
  if numeric {
    match (parse_number(a), parse_number(b)) {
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
        let ord = a.lexical_compare(b)
        if descending {
          -ord
        } else {
          ord
        }
      }
    }
  } else {
    let ord = a.lexical_compare(b)
    if descending {
      -ord
    } else {
      ord
    }
  }
}

///|
/// Concatenate two tables with the same header (trimmed
/// compare). Returns `None` when headers differ.
pub fn Table::concat(self : Table, other : Table) -> Table? {
  if self.header.length() != other.header.length() {
    return None
  }
  for i in 0..<self.header.length() {
    if self.header[i].trim().to_owned() != other.header[i].trim().to_owned() {
      return None
    }
  }
  let rows = copy_rows(self.rows)
  for row in other.rows {
    rows.push(normalize_row(row, self.header.length()))
  }
  Some({ header: self.header, aligns: self.aligns, rows, })
}

///|
/// Build a table from parts, normalizing alignments and row
/// widths. Missing alignments default to `Default`.
pub fn make_table(
  header : Array[String],
  rows : Array[Array[String]],
  aligns~ : Array[Align] = [],
) -> Table {
  let full_aligns : Array[Align] = []
  for i in 0..<header.length() {
    full_aligns.push(if i < aligns.length() { aligns[i] } else { Default })
  }
  let norm : Array[Array[String]] = []
  for row in rows {
    norm.push(normalize_row(row, header.length()))
  }
  { header, aligns: full_aligns, rows: norm, }
}
