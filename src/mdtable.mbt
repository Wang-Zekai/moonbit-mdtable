///|
/// Column alignment declared by the GFM delimiter row
/// (`:---` left, `---:` right, `:---:` center, `---` default).
pub enum Align {
  Default
  Left
  Center
  Right
} derive(Eq, Show)

///|
/// A parsed Markdown table: header cells, per-column alignment,
/// and body rows. All rows are expected to have the same number
/// of cells as the header; the parser (planned) enforces this
/// and reports violations with line numbers.
pub struct Table {
  header : Array[String]
  aligns : Array[Align]
  rows : Array[Array[String]]
} derive(Eq, Show)

///|
/// Number of columns, derived from the header.
pub fn Table::column_count(self : Table) -> Int {
  self.header.length()
}

///|
/// Number of body rows (excluding header and delimiter row).
pub fn Table::row_count(self : Table) -> Int {
  self.rows.length()
}

// Planned, to be implemented in follow-up commits:
// - pub fn parse(input : String) -> Table raise ParseError
// - pub fn Table::render(self : Table) -> String
//   (display-width aware padding, CJK wide chars count as 2)
// - pub fn Table::sort_by(self : Table, col : Int, numeric : Bool) -> Table
