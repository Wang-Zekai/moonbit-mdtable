///|
/// Index of the column named `name`, or -1. Matching is exact
/// after trimming both sides, so `" EM "` finds header `"EM"`.
pub fn Table::column_index(self : Table, name : String) -> Int32 {
  let target = name.trim().to_owned()
  for i, h in self.header {
    if h.trim().to_owned() == target {
      return i
    }
  }
  -1
}

///|
/// True when a column with this name exists.
pub fn Table::has_column(self : Table, name : String) -> Bool {
  self.column_index(name) >= 0
}

///|
/// All values in column `col` (body rows only). Empty when
/// `col` is out of range.
pub fn Table::column(self : Table, col : Int32) -> Array[String] {
  let out : Array[String] = []
  if col < 0 || col >= self.header.length() {
    return out
  }
  for row in self.rows {
    out.push(row[col])
  }
  out
}

///|
/// All values in the named column; empty when absent.
pub fn Table::column_named(self : Table, name : String) -> Array[String] {
  self.column(self.column_index(name))
}

///|
fn copy_rows(rows : Array[Array[String]]) -> Array[Array[String]] {
  let out : Array[Array[String]] = []
  for row in rows {
    let copy : Array[String] = []
    for cell in row {
      copy.push(cell)
    }
    out.push(copy)
  }
  out
}

///|
fn Table::valid_col(self : Table, col : Int32) -> Bool {
  col >= 0 && col < self.header.length()
}

///|
/// Keep only the given columns, in the given order. Out-of-range
/// indexes are skipped; an empty result returns the table as-is.
pub fn Table::select_columns(self : Table, cols : Array[Int32]) -> Table {
  let keep : Array[Int32] = []
  for c in cols {
    if self.valid_col(c) {
      keep.push(c)
    }
  }
  if keep.length() == 0 {
    return self
  }
  let header : Array[String] = []
  let aligns : Array[Align] = []
  for c in keep {
    header.push(self.header[c])
    aligns.push(self.aligns[c])
  }
  let rows : Array[Array[String]] = []
  for row in self.rows {
    let cells : Array[String] = []
    for c in keep {
      cells.push(row[c])
    }
    rows.push(cells)
  }
  { header, aligns, rows, }
}

///|
/// Keep only the named columns, in the given order. Unknown
/// names are skipped.
pub fn Table::select_named(self : Table, names : Array[String]) -> Table {
  let cols : Array[Int32] = []
  for name in names {
    let idx = self.column_index(name)
    if idx >= 0 {
      cols.push(idx)
    }
  }
  self.select_columns(cols)
}

///|
/// Drop one column. Dropping the last remaining column or an
/// out-of-range index returns the table unchanged.
pub fn Table::drop_column(self : Table, col : Int32) -> Table {
  if !self.valid_col(col) || self.header.length() <= 1 {
    return self
  }
  let keep : Array[Int32] = []
  for i in 0..<self.header.length() {
    if i != col {
      keep.push(i)
    }
  }
  self.select_columns(keep)
}

///|
/// Drop the named column (no-op when absent).
pub fn Table::drop_named(self : Table, name : String) -> Table {
  self.drop_column(self.column_index(name))
}

///|
/// Insert a new column at position `at` (clamped to
/// `0..=column_count`). `values` supplies body cells; missing
/// entries become empty, extras are ignored.
pub fn Table::insert_column(
  self : Table,
  at : Int32,
  name : String,
  values : Array[String],
  align~ : Align = Default,
) -> Table {
  let pos = clamp(at, 0, self.header.length())
  let header : Array[String] = []
  let aligns : Array[Align] = []
  for i in 0..<self.header.length() {
    if i == pos {
      header.push(name)
      aligns.push(align)
    }
    header.push(self.header[i])
    aligns.push(self.aligns[i])
  }
  if pos == self.header.length() {
    header.push(name)
    aligns.push(align)
  }
  let rows : Array[Array[String]] = []
  for r, row in self.rows {
    let cells : Array[String] = []
    for i in 0..<row.length() {
      if i == pos {
        cells.push(if r < values.length() { values[r] } else { "" })
      }
      cells.push(row[i])
    }
    if pos == row.length() {
      cells.push(if r < values.length() { values[r] } else { "" })
    }
    rows.push(cells)
  }
  { header, aligns, rows, }
}

///|
/// Append a column at the right edge (see `insert_column`).
pub fn Table::append_column(
  self : Table,
  name : String,
  values : Array[String],
  align~ : Align = Default,
) -> Table {
  self.insert_column(self.header.length(), name, values, align~)
}

///|
fn clamp(x : Int32, lo : Int32, hi : Int32) -> Int32 {
  if x < lo {
    lo
  } else if x > hi {
    hi
  } else {
    x
  }
}

///|
/// Rename one column header.
pub fn Table::rename_column(self : Table, col : Int32, name : String) -> Table {
  if !self.valid_col(col) {
    return self
  }
  let header : Array[String] = []
  for i, h in self.header {
    header.push(if i == col { name } else { h })
  }
  { header, aligns: self.aligns, rows: copy_rows(self.rows), }
}

///|
/// Rename the named column (no-op when absent).
pub fn Table::rename_named(self : Table, old : String, new : String) -> Table {
  self.rename_column(self.column_index(old), new)
}

///|
/// Move column `from` to position `to`, shifting others.
pub fn Table::move_column(self : Table, from : Int32, to : Int32) -> Table {
  if !self.valid_col(from) || !self.valid_col(to) || from == to {
    return self
  }
  let order : Array[Int32] = []
  for i in 0..<self.header.length() {
    if i != from {
      order.push(i)
    }
  }
  let cols : Array[Int32] = []
  for i, c in order {
    if i == to {
      cols.push(from)
    }
    cols.push(c)
  }
  if to >= order.length() {
    cols.push(from)
  }
  self.select_columns(cols)
}

///|
/// Replace every cell in column `col` with `f(cell)`.
pub fn Table::map_column(
  self : Table,
  col : Int32,
  f : (String) -> String,
) -> Table {
  if !self.valid_col(col) {
    return self
  }
  let rows : Array[Array[String]] = []
  for row in self.rows {
    let cells : Array[String] = []
    for i, cell in row {
      cells.push(if i == col { f(cell) } else { cell })
    }
    rows.push(cells)
  }
  { header: self.header, aligns: self.aligns, rows, }
}

///|
/// Set one cell. Out-of-range indexes are a no-op.
pub fn Table::set_cell(
  self : Table,
  row : Int32,
  col : Int32,
  value : String,
) -> Table {
  if row < 0 || row >= self.rows.length() || !self.valid_col(col) {
    return self
  }
  let rows = copy_rows(self.rows)
  rows[row][col] = value
  { header: self.header, aligns: self.aligns, rows, }
}

///|
/// Read one cell; empty string when out of range.
pub fn Table::cell(self : Table, row : Int32, col : Int32) -> String {
  if row < 0 || row >= self.rows.length() || !self.valid_col(col) {
    return ""
  }
  self.rows[row][col]
}

///|
/// Change the alignment of one column.
pub fn Table::set_align(self : Table, col : Int32, align : Align) -> Table {
  if !self.valid_col(col) {
    return self
  }
  let aligns : Array[Align] = []
  for i, a in self.aligns {
    aligns.push(if i == col { align } else { a })
  }
  { header: self.header, aligns, rows: copy_rows(self.rows), }
}

///|
/// Transpose: header becomes the first column. The new header
/// is `corner` followed by the old first-column values; each
/// old column becomes a row. Alignments reset to `Default`
/// except the first column, which is `Left`.
pub fn Table::transpose(self : Table, corner~ : String = "") -> Table {
  let header : Array[String] = [corner]
  for row in self.rows {
    header.push(row[0])
  }
  let aligns : Array[Align] = [Left]
  for _ in self.rows {
    aligns.push(Default)
  }
  let rows : Array[Array[String]] = []
  for c in 1..<self.header.length() {
    let cells : Array[String] = [self.header[c]]
    for row in self.rows {
      cells.push(row[c])
    }
    rows.push(cells)
  }
  { header, aligns, rows, }
}
