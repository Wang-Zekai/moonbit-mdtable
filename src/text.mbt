///|
/// True for zero-width code points: combining marks, variation
/// selectors, zero-width joiner/space, and control characters.
/// These must not add display width when aligning columns.
pub fn is_zero_width(c : Char) -> Bool {
  let cp = c.to_int()
  cp < 0x20 ||
  (cp >= 0x7F && cp <= 0x9F) ||
  (cp >= 0x300 && cp <= 0x36F) ||
  (cp >= 0x483 && cp <= 0x489) ||
  (cp >= 0x591 && cp <= 0x5BD) ||
  cp == 0x5BF ||
  (cp >= 0x5C1 && cp <= 0x5C2) ||
  (cp >= 0x5C4 && cp <= 0x5C7) ||
  (cp >= 0x610 && cp <= 0x61A) ||
  (cp >= 0x64B && cp <= 0x65F) ||
  cp == 0x670 ||
  (cp >= 0x6D6 && cp <= 0x6DC) ||
  (cp >= 0x6DF && cp <= 0x6E4) ||
  (cp >= 0x6E7 && cp <= 0x6E8) ||
  (cp >= 0x6EA && cp <= 0x6ED) ||
  (cp >= 0x711 && cp <= 0x71A) ||
  (cp >= 0x74D && cp <= 0x7B1) ||
  (cp >= 0x7EB && cp <= 0x7F3) ||
  (cp >= 0x816 && cp <= 0x819) ||
  (cp >= 0x81B && cp <= 0x823) ||
  (cp >= 0x825 && cp <= 0x827) ||
  (cp >= 0x829 && cp <= 0x82D) ||
  (cp >= 0x859 && cp <= 0x85B) ||
  (cp >= 0x8D4 && cp <= 0x902) ||
  cp == 0x93A ||
  cp == 0x93C ||
  (cp >= 0x941 && cp <= 0x948) ||
  (cp >= 0x94D && cp <= 0x94D) ||
  (cp >= 0x951 && cp <= 0x957) ||
  (cp >= 0x962 && cp <= 0x963) ||
  cp == 0x981 ||
  cp == 0x9BC ||
  (cp >= 0x9C1 && cp <= 0x9C4) ||
  cp == 0x9CD ||
  (cp >= 0x9E2 && cp <= 0x9E3) ||
  (cp >= 0xFE00 && cp <= 0xFE0F) ||
  (cp >= 0xFE20 && cp <= 0xFE2F) ||
  cp == 0x200B ||
  cp == 0x200C ||
  cp == 0x200D ||
  cp == 0xFEFF
}

///|
/// True for emoji / pictograph ranges that terminals render
/// double-width.
pub fn is_emoji(c : Char) -> Bool {
  let cp = c.to_int()
  (cp >= 0x1F300 && cp <= 0x1F64F) ||
  (cp >= 0x1F680 && cp <= 0x1F6FF) ||
  (cp >= 0x1F900 && cp <= 0x1F9FF) ||
  (cp >= 0x1FA70 && cp <= 0x1FAFF) ||
  (cp >= 0x2600 && cp <= 0x26FF) ||
  (cp >= 0x2700 && cp <= 0x27BF) ||
  (cp >= 0x1F000 && cp <= 0x1F02F) ||
  (cp >= 0x1F0A0 && cp <= 0x1F0FF) ||
  (cp >= 0x1F100 && cp <= 0x1F1FF) ||
  (cp >= 0x1F200 && cp <= 0x1F2FF)
}

///|
/// Refined display width: zero-width marks count 0, emoji and
/// CJK wide chars count 2, everything else 1. Prefer this over
/// `char_width` for user-facing alignment.
pub fn char_display_width(c : Char) -> Int32 {
  if is_zero_width(c) {
    0
  } else if is_emoji(c) {
    2
  } else {
    char_width(c)
  }
}

///|
/// Refined display width of a string (see `char_display_width`).
pub fn text_width(s : String) -> Int32 {
  let mut w = 0
  for c in s {
    w += char_display_width(c)
  }
  w
}

///|
/// Truncate to at most `max_width` display columns, appending
/// `ellipsis` (default `…`, width 1) when truncated. Never
/// splits a wide character: a CJK char that would straddle the
/// boundary is dropped entirely.
pub fn truncate_width(
  s : String,
  max_width : Int32,
  ellipsis~ : String = "…",
) -> String {
  if text_width(s) <= max_width {
    return s
  }
  let budget = max_width - text_width(ellipsis)
  if budget < 0 {
    return ellipsis
  }
  let buf = StringBuilder()
  let mut used = 0
  for c in s {
    let w = char_display_width(c)
    if used + w > budget {
      break
    }
    buf.write_char(c)
    used += w
  }
  buf.write_string(ellipsis)
  buf.to_string()
}

///|
/// Wrap text into lines of at most `width` display columns.
/// Breaks on spaces when possible; long words (including CJK
/// runs without spaces) are hard-wrapped by display width.
pub fn wrap_width(s : String, width : Int32) -> Array[String] {
  if width <= 0 {
    return [s]
  }
  let lines : Array[String] = []
  for paragraph in split_lines(s) {
    wrap_paragraph(paragraph, width, lines)
  }
  if lines.length() == 0 {
    lines.push("")
  }
  lines
}

///|
fn wrap_paragraph(
  paragraph : String,
  width : Int32,
  lines : Array[String],
) -> Unit {
  let words = split_words(paragraph)
  if words.length() == 0 {
    lines.push("")
    return
  }
  let mut current = ""
  for word in words {
    if text_width(word) > width {
      if current != "" {
        lines.push(current)
        current = ""
      }
      let chunks = hard_wrap(word, width)
      for i, chunk in chunks {
        if i + 1 < chunks.length() {
          lines.push(chunk)
        } else {
          current = chunk
        }
      }
    } else if current == "" {
      current = word
    } else if text_width(current) + 1 + text_width(word) <= width {
      current = current + " " + word
    } else {
      lines.push(current)
      current = word
    }
  }
  if current != "" || lines.length() == 0 {
    lines.push(current)
  }
}

///|
fn split_words(s : String) -> Array[String] {
  let words : Array[String] = []
  let mut cur : Array[Char] = []
  for c in s {
    if c == ' ' || c == '\t' {
      if cur.length() > 0 {
        words.push(chars_to_string(cur))
        cur = []
      }
    } else {
      cur.push(c)
    }
  }
  if cur.length() > 0 {
    words.push(chars_to_string(cur))
  }
  words
}

///|
fn hard_wrap(word : String, width : Int32) -> Array[String] {
  let chunks : Array[String] = []
  let mut buf = StringBuilder()
  let mut used = 0
  for c in word {
    let w = char_display_width(c)
    if used + w > width && used > 0 {
      chunks.push(buf.to_string())
      buf = StringBuilder()
      used = 0
    }
    buf.write_char(c)
    used += w
  }
  chunks.push(buf.to_string())
  chunks
}

///|
/// Strip inline Markdown from a cell, keeping the readable
/// text: `**bold**` → `bold`, `` `code` `` → `code`,
/// `[text](url)` → `text`, `![alt](src)` → `alt`,
/// `~~gone~~` → `gone`, `<br>` → space.
pub fn strip_inline(s : String) -> String {
  let chars = s.to_array()
  let buf = StringBuilder()
  let mut i = 0
  while i < chars.length() {
    let c = chars[i]
    if c == '!' && i + 1 < chars.length() && chars[i + 1] == '[' {
      i = write_link_text(chars, i + 1, buf)
    } else if c == '[' {
      i = write_link_text(chars, i, buf)
    } else if c == '<' && match_at(chars, i, "<br>") {
      buf.write_char(' ')
      i += 4
    } else if c == '*' || c == '_' || c == '~' {
      // Skip emphasis marker runs.
      while i < chars.length() && chars[i] == c {
        i += 1
      }
    } else if c == '`' {
      while i < chars.length() && chars[i] == '`' {
        i += 1
      }
    } else if c == '\\' && i + 1 < chars.length() {
      buf.write_char(chars[i + 1])
      i += 2
    } else {
      buf.write_char(c)
      i += 1
    }
  }
  buf.to_string()
}

///|
/// At `chars[start] == '['`: write the bracketed text and skip
/// a following `(url)`; return the next index. When there is
/// no closing bracket, write `[` literally.
fn write_link_text(
  chars : Array[Char],
  start : Int32,
  buf : StringBuilder,
) -> Int32 {
  let mut close = -1
  let mut i = start + 1
  while i < chars.length() {
    if chars[i] == ']' {
      close = i
      break
    }
    i += 1
  }
  if close < 0 {
    buf.write_char('[')
    return start + 1
  }
  let lo = start + 1
  for j in lo..<close {
    buf.write_char(chars[j])
  }
  let mut next = close + 1
  if next < chars.length() && chars[next] == '(' {
    while next < chars.length() && chars[next] != ')' {
      next += 1
    }
    if next < chars.length() {
      next += 1
    }
  }
  next
}

///|
fn match_at(chars : Array[Char], start : Int32, pat : String) -> Bool {
  let p = pat.to_array()
  if start + p.length() > chars.length() {
    return false
  }
  for i in 0..<p.length() {
    if chars[start + i] != p[i] {
      return false
    }
  }
  true
}

///|
/// Plain-text version of the table: inline Markdown stripped
/// from every cell (useful before CSV/JSON export).
pub fn Table::plain_text(self : Table) -> Table {
  let header : Array[String] = []
  for h in self.header {
    header.push(strip_inline(h))
  }
  let rows : Array[Array[String]] = []
  for row in self.rows {
    let cells : Array[String] = []
    for cell in row {
      cells.push(strip_inline(cell))
    }
    rows.push(cells)
  }
  { header, aligns: self.aligns, rows, }
}
