///|
/// How `join` handles left rows without a match on the right.
#derive(Eq, Debug)
pub enum JoinKind {
  Inner
  LeftJoin
}

///|
/// Join two tables on a shared key column name (like SQL).
/// The key column appears once; right-side columns whose names
/// collide with left columns get a `_r` suffix. `Inner` drops
/// unmatched left rows; `LeftJoin` keeps them with empty
/// right cells. Returns `None` when either table lacks the key.
pub fn Table::join(
  self : Table,
  other : Table,
  key : String,
  kind~ : JoinKind = Inner,
) -> Table? {
  let left_key = self.column_index(key)
  let right_key = other.column_index(key)
  if left_key < 0 || right_key < 0 {
    return None
  }
  let header : Array[String] = []
  let aligns : Array[Align] = []
  for i, h in self.header {
    header.push(h)
    aligns.push(self.aligns[i])
  }
  let right_cols : Array[Int32] = []
  for i, h in other.header {
    if i != right_key {
      right_cols.push(i)
      header.push(if self.has_column(h) { "\{h}_r" } else { h })
      aligns.push(other.aligns[i])
    }
  }
  let rows : Array[Array[String]] = []
  for left_row in self.rows {
    let mut matched = false
    for right_row in other.rows {
      if right_row[right_key].trim().to_owned() ==
        left_row[left_key].trim().to_owned() {
        matched = true
        let cells : Array[String] = []
        for cell in left_row {
          cells.push(cell)
        }
        for c in right_cols {
          cells.push(right_row[c])
        }
        rows.push(cells)
      }
    }
    if !matched && kind == LeftJoin {
      let cells : Array[String] = []
      for cell in left_row {
        cells.push(cell)
      }
      for _ in right_cols {
        cells.push("")
      }
      rows.push(cells)
    }
  }
  Some({ header, aligns, rows, })
}

///|
/// Inferred type of a column's values.
#derive(Eq, Debug)
pub enum ColumnType {
  Integer
  Float
  Boolean
  Date
  Text
  Empty
}

///|
/// Infer a column's type from its non-empty cells: all integers
/// → `Integer`, all numbers → `Float`, all true/false →
/// `Boolean`, all `YYYY-MM-DD` → `Date`, otherwise `Text`;
/// no values → `Empty`.
pub fn Table::infer_type(self : Table, col : Int32) -> ColumnType {
  let mut seen = 0
  let mut all_int = true
  let mut all_num = true
  let mut all_bool = true
  let mut all_date = true
  for cell in self.column(col) {
    let v = cell.trim().to_owned()
    if v != "" {
      seen += 1
      if !is_integer_text(v) {
        all_int = false
      }
      match parse_number(v) {
        Some(_) => ()
        None => all_num = false
      }
      if !is_bool_text(v) {
        all_bool = false
      }
      if !is_date_text(v) {
        all_date = false
      }
    }
  }
  if seen == 0 {
    Empty
  } else if all_int {
    Integer
  } else if all_num {
    Float
  } else if all_bool {
    Boolean
  } else if all_date {
    Date
  } else {
    Text
  }
}

///|
fn is_integer_text(s : String) -> Bool {
  let chars = s.to_array()
  if chars.length() == 0 {
    return false
  }
  let mut i = 0
  if chars[0] == '-' || chars[0] == '+' {
    i = 1
  }
  if i >= chars.length() {
    return false
  }
  while i < chars.length() {
    if chars[i] < '0' || chars[i] > '9' {
      return false
    }
    i += 1
  }
  true
}

///|
fn is_bool_text(s : String) -> Bool {
  let lower = lower_ascii(s)
  lower == "true" || lower == "false" || lower == "yes" || lower == "no"
}

///|
/// ASCII-only lowercase (headers/keywords; CJK untouched).
pub fn lower_ascii(s : String) -> String {
  let buf = StringBuilder()
  for c in s {
    if c >= 'A' && c <= 'Z' {
      buf.write_char(Char::from_int(c.to_int() + 32))
    } else {
      buf.write_char(c)
    }
  }
  buf.to_string()
}

///|
/// ASCII-only uppercase.
pub fn upper_ascii(s : String) -> String {
  let buf = StringBuilder()
  for c in s {
    if c >= 'a' && c <= 'z' {
      buf.write_char(Char::from_int(c.to_int() - 32))
    } else {
      buf.write_char(c)
    }
  }
  buf.to_string()
}

///|
fn is_date_text(s : String) -> Bool {
  let chars = s.to_array()
  if chars.length() != 10 {
    return false
  }
  if chars[4] != '-' || chars[7] != '-' {
    return false
  }
  for i, c in chars {
    if i != 4 && i != 7 && (c < '0' || c > '9') {
      return false
    }
  }
  let month = digit_at(chars, 5) * 10 + digit_at(chars, 6)
  let day = digit_at(chars, 8) * 10 + digit_at(chars, 9)
  month >= 1 && month <= 12 && day >= 1 && day <= 31
}

///|
fn digit_at(chars : Array[Char], i : Int32) -> Int32 {
  chars[i].to_int() - '0'.to_int()
}

///|
/// Schema summary: one `name: Type` line per column.
pub fn Table::schema(self : Table) -> Array[String] {
  let lines : Array[String] = []
  for c in 0..<self.header.length() {
    let kind = match self.infer_type(c) {
      Integer => "Integer"
      Float => "Float"
      Boolean => "Boolean"
      Date => "Date"
      Text => "Text"
      Empty => "Empty"
    }
    lines.push("\{self.header[c]}: \{kind}")
  }
  lines
}

///|
/// Sort each column by its inferred type: numeric columns get
/// right alignment, others left. Returns a copy with updated
/// alignments (handy after CSV import).
pub fn Table::auto_align(self : Table) -> Table {
  let aligns : Array[Align] = []
  for c in 0..<self.header.length() {
    aligns.push(
      match self.infer_type(c) {
        Integer | Float => Right
        Boolean | Date => Center
        _ => Left
      },
    )
  }
  { header: self.header, aligns, rows: copy_rows(self.rows), }
}
