///|
/// Numeric values of a column, skipping empty/non-numeric cells.
pub fn Table::numeric_column(self : Table, col : Int32) -> Array[Double] {
  let out : Array[Double] = []
  if col < 0 || col >= self.header.length() {
    return out
  }
  for row in self.rows {
    match parse_number(row[col]) {
      Some(v) => out.push(v)
      None => ()
    }
  }
  out
}

///|
/// Sum of a numeric column (0 when no numeric cells).
pub fn Table::sum(self : Table, col : Int32) -> Double {
  let mut total = 0.0
  for v in self.numeric_column(col) {
    total += v
  }
  total
}

///|
/// Mean of a numeric column; `None` when no numeric cells.
pub fn Table::mean(self : Table, col : Int32) -> Double? {
  let values = self.numeric_column(col)
  if values.length() == 0 {
    return None
  }
  Some(self.sum(col) / values.length().to_double())
}

///|
/// Smallest numeric value in a column.
pub fn Table::min_value(self : Table, col : Int32) -> Double? {
  let values = self.numeric_column(col)
  if values.length() == 0 {
    return None
  }
  let mut best = values[0]
  for v in values {
    if v < best {
      best = v
    }
  }
  Some(best)
}

///|
/// Largest numeric value in a column.
pub fn Table::max_value(self : Table, col : Int32) -> Double? {
  let values = self.numeric_column(col)
  if values.length() == 0 {
    return None
  }
  let mut best = values[0]
  for v in values {
    if v > best {
      best = v
    }
  }
  Some(best)
}

///|
/// Median of a numeric column.
pub fn Table::median(self : Table, col : Int32) -> Double? {
  let values = self.numeric_column(col)
  if values.length() == 0 {
    return None
  }
  values.sort_by(fn(a, b) { if a < b { -1 } else if a > b { 1 } else { 0 } })
  let mid = values.length() / 2
  if values.length() % 2 == 1 {
    Some(values[mid])
  } else {
    Some((values[mid - 1] + values[mid]) / 2.0)
  }
}

///|
/// Count of non-empty cells in a column.
pub fn Table::count_filled(self : Table, col : Int32) -> Int32 {
  let mut n = 0
  for cell in self.column(col) {
    if cell.trim() != "" {
      n += 1
    }
  }
  n
}

///|
/// Distinct values of a column, in first-appearance order.
pub fn Table::distinct(self : Table, col : Int32) -> Array[String] {
  let out : Array[String] = []
  for cell in self.column(col) {
    if !out.contains(cell) {
      out.push(cell)
    }
  }
  out
}

///|
/// Format a number without trailing zeros: `46.330000` becomes
/// `46.33`, `10.0` becomes `10`. Six decimal places max.
pub fn format_number(v : Double) -> String {
  if v == 0.0 {
    return "0"
  }
  let negative = v < 0.0
  let magnitude = if negative { -v } else { v }
  // Round to 6 decimal places before splitting, so binary
  // floating point noise (46.329999...) prints as 46.33.
  let scaled = (magnitude * 1000000.0 + 0.5).to_int()
  let int_part = scaled / 1000000
  let mut rest = (scaled % 1000000).to_double() / 1000000.0
  let mut frac_digits : Array[Char] = []
  for _ in 0..<6 {
    rest *= 10.0
    let d = rest.to_int()
    frac_digits.push(digit_char(d))
    rest -= d.to_double()
  }
  while frac_digits.length() > 0 && frac_digits[frac_digits.length() - 1] == '0' {
    let kept : Array[Char] = []
    let keep = frac_digits.length() - 1
    for i in 0..<keep {
      kept.push(frac_digits[i])
    }
    frac_digits = kept
  }
  let buf = StringBuilder()
  if negative {
    buf.write_char('-')
  }
  buf.write_string(int_to_string(int_part))
  if frac_digits.length() > 0 {
    buf.write_char('.')
    buf.write_string(chars_to_string(frac_digits))
  }
  buf.to_string()
}

///|
fn digit_char(d : Int32) -> Char {
  "0123456789".to_array()[clamp(d, 0, 9)]
}

///|
fn int_to_string(n : Int32) -> String {
  if n == 0 {
    return "0"
  }
  let mut rest = n
  let digits : Array[Char] = []
  while rest > 0 {
    digits.push(digit_char(rest % 10))
    rest /= 10
  }
  let out : Array[Char] = []
  let mut i = digits.length() - 1
  while i >= 0 {
    out.push(digits[i])
    i -= 1
  }
  chars_to_string(out)
}

///|
/// Group rows by the value in `group_col` and aggregate the
/// numeric `value_col` with `op` ("sum", "mean", "count",
/// "min", "max"). Result columns: the group header and
/// `<value header>_<op>`, groups in first-appearance order,
/// value column right-aligned.
pub fn Table::group_by(
  self : Table,
  group_col : Int32,
  value_col : Int32,
  op~ : String = "sum",
) -> Table {
  let groups = self.distinct(group_col)
  let rows : Array[Array[String]] = []
  for group in groups {
    let subset = self.where_eq(group_col, group)
    let value = match op {
      "mean" =>
        match subset.mean(value_col) {
          Some(v) => format_number(v)
          None => ""
        }
      "count" => int_to_string(subset.count_filled(value_col))
      "min" =>
        match subset.min_value(value_col) {
          Some(v) => format_number(v)
          None => ""
        }
      "max" =>
        match subset.max_value(value_col) {
          Some(v) => format_number(v)
          None => ""
        }
      _ => format_number(subset.sum(value_col))
    }
    rows.push([group, value])
  }
  let group_name = if group_col >= 0 && group_col < self.header.length() {
    self.header[group_col]
  } else {
    "group"
  }
  let value_name = if value_col >= 0 && value_col < self.header.length() {
    self.header[value_col]
  } else {
    "value"
  }
  make_table([group_name, "\{value_name}_\{op}"], rows, aligns=[Default, Right])
}

///|
/// Value counts of a column as a two-column table
/// (`value`, `count`), most frequent first.
pub fn Table::value_counts(self : Table, col : Int32) -> Table {
  let counts = self.group_by(col, col, op="count")
  let name = if col >= 0 && col < self.header.length() {
    self.header[col]
  } else {
    "value"
  }
  counts
  .rename_column(0, name)
  .rename_column(1, "count")
  .sort_by(1, numeric=true, descending=true)
}

///|
/// Append a summary row (default label `合计` in the first
/// column) with the sum of every numeric column; non-numeric
/// columns stay empty.
pub fn Table::with_total_row(self : Table, label~ : String = "合计") -> Table {
  let cells : Array[String] = []
  for c in 0..<self.header.length() {
    if c == 0 {
      cells.push(label)
    } else if self.numeric_column(c).length() > 0 {
      cells.push(format_number(self.sum(c)))
    } else {
      cells.push("")
    }
  }
  self.append_row(cells)
}

///|
/// One-line summary per numeric column, for reports:
/// `EM: n=2 sum=91.25 mean=45.625 min=44.92 max=46.33`.
pub fn Table::summarize(self : Table) -> Array[String] {
  let lines : Array[String] = []
  for c in 0..<self.header.length() {
    let values = self.numeric_column(c)
    if values.length() > 0 {
      let mean = match self.mean(c) {
        Some(v) => format_number(v)
        None => "-"
      }
      let lo = match self.min_value(c) {
        Some(v) => format_number(v)
        None => "-"
      }
      let hi = match self.max_value(c) {
        Some(v) => format_number(v)
        None => "-"
      }
      lines.push(
        "\{self.header[c]}: n=\{values.length()} sum=\{format_number(self.sum(c))} mean=\{mean} min=\{lo} max=\{hi}",
      )
    }
  }
  lines
}
