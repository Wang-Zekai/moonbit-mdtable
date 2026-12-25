///|
/// Result of running the command-line interface: text to print
/// and a process exit code (0 success, 1 data error, 2 usage).
#derive(Eq, Debug)
pub struct CliResult {
  output : String
  exit_code : Int32
}

///|
pub const CLI_VERSION : String = "0.2.0"

///|
pub fn cli_help() -> String {
  join_lines([
    "mdtable \{CLI_VERSION} - Markdown table toolkit",
    "",
    "Usage: mdtable <command> [options] --input <text>",
    "       (\\n in --input text is decoded to a newline;",
    "        without --input a built-in demo table is used)",
    "",
    "Commands:",
    "  format            Align a Markdown table (default)",
    "  compact           Render compact Markdown",
    "  ascii             Render an ASCII grid",
    "  html              Render HTML",
    "  json              Render JSON array of objects",
    "  csv               Convert Markdown table to CSV",
    "  tsv               Convert Markdown table to TSV",
    "  from-csv          Convert CSV to Markdown",
    "  from-tsv          Convert TSV to Markdown",
    "  sort              Sort rows (see --col/--numeric/--desc)",
    "  check             Diagnose table text, exit 1 on errors",
    "  stats             Per-numeric-column summary",
    "  extract           Extract all tables from a document",
    "  help              Show this help",
    "  version           Show version",
    "",
    "Options:",
    "  --input <text>    Input text (\\n and \\t are decoded)",
    "  --col <n>         Column index for sort (0-based)",
    "  --numeric         Sort numerically",
    "  --desc            Sort descending",
    "  --total           Append a total row (format/sort)",
  ])
}

///|
fn demo_input() -> String {
  "| 模型 | EM | 备注 |\n|---|---:|---|\n|Qwen3-4B|44.92|基线|\n|递归 OV|46.33|多跳检索|"
}

///|
/// Decode `\n` / `\t` escape sequences in a CLI argument so a
/// whole table can be passed on one shell line.
pub fn decode_escapes(s : String) -> String {
  let chars = s.to_array()
  let buf = StringBuilder()
  let mut i = 0
  while i < chars.length() {
    if chars[i] == '\\' && i + 1 < chars.length() {
      match chars[i + 1] {
        'n' => {
          buf.write_char('\n')
          i += 2
        }
        't' => {
          buf.write_char('\t')
          i += 2
        }
        '\\' => {
          buf.write_char('\\')
          i += 2
        }
        _ => {
          buf.write_char(chars[i])
          i += 1
        }
      }
    } else {
      buf.write_char(chars[i])
      i += 1
    }
  }
  buf.to_string()
}

///|
struct CliOptions {
  command : String
  input : String
  input_given : Bool
  col : Int32
  numeric : Bool
  descending : Bool
  total : Bool
  error : String
}

///|
fn parse_cli_args(args : Array[String]) -> CliOptions {
  let mut command = "format"
  let mut input = ""
  let mut input_given = false
  let mut col = 0
  let mut numeric = false
  let mut descending = false
  let mut total = false
  let mut error = ""
  let mut i = 0
  let mut seen_command = false
  while i < args.length() {
    let arg = args[i]
    if arg == "--help" || arg == "-h" {
      command = "help"
      seen_command = true
      i += 1
    } else if arg == "--version" {
      command = "version"
      seen_command = true
      i += 1
    } else if arg == "--input" {
      input_given = true
      if i + 1 < args.length() {
        input = decode_escapes(args[i + 1])
        i += 2
      } else {
        error = "--input needs a value"
        i += 1
      }
    } else if arg == "--col" {
      if i + 1 < args.length() {
        match parse_small_int(args[i + 1]) {
          Some(n) => col = n
          None => error = "--col needs an integer, got \"\{args[i + 1]}\""
        }
        i += 2
      } else {
        error = "--col needs a value"
        i += 1
      }
    } else if arg == "--numeric" {
      numeric = true
      i += 1
    } else if arg == "--desc" {
      descending = true
      i += 1
    } else if arg == "--total" {
      total = true
      i += 1
    } else if arg.has_prefix("--") {
      error = "unknown option \{arg}"
      i += 1
    } else if !seen_command {
      command = arg
      seen_command = true
      i += 1
    } else {
      error = "unexpected argument \"\{arg}\""
      i += 1
    }
  }
  if !input_given {
    input = demo_input()
  }
  { command, input, input_given, col, numeric, descending, total, error, }
}

///|
fn parse_small_int(s : String) -> Int32? {
  let chars = s.trim().to_owned().to_array()
  if chars.length() == 0 {
    return None
  }
  let mut i = 0
  let mut sign = 1
  if chars[0] == '-' {
    sign = -1
    i = 1
  }
  let mut value = 0
  let mut digits = 0
  while i < chars.length() {
    let c = chars[i]
    if c < '0' || c > '9' {
      return None
    }
    value = value * 10 + (c.to_int() - '0'.to_int())
    digits += 1
    i += 1
  }
  if digits == 0 {
    None
  } else {
    Some(sign * value)
  }
}

///|
fn ok(output : String) -> CliResult {
  { output, exit_code: 0, }
}

///|
fn fail(output : String, code : Int32) -> CliResult {
  { output, exit_code: code, }
}

///|
/// Run the CLI over `args` (excluding the program name). Pure
/// and testable: the executable in `src/cmd/main` only wires
/// process arguments and printing to this function.
pub fn run_cli(args : Array[String]) -> CliResult {
  let opts = parse_cli_args(args)
  if opts.error != "" {
    return fail("error: \{opts.error}\n\n\{cli_help()}", 2)
  }
  if opts.input_given &&
    opts.input.trim() == "" &&
    opts.command != "help" &&
    opts.command != "version" {
    return fail("error: --input is empty", 2)
  }
  match opts.command {
    "help" | "--help" | "-h" => ok(cli_help())
    "version" | "--version" => ok("mdtable \{CLI_VERSION}")
    "check" => {
      let diags = diagnose(opts.input)
      if diags.length() == 0 {
        ok("ok: no problems found")
      } else {
        fail(format_diagnostics(diags), if has_errors(diags) { 1 } else { 0 })
      }
    }
    "extract" => {
      let tables = extract_tables(opts.input)
      if tables.length() == 0 {
        fail("no tables found", 1)
      } else {
        let parts : Array[String] = []
        for located in tables {
          parts.push(
            "<!-- lines \{located.start_line}-\{located.end_line} -->\n\{located.table.render()}",
          )
        }
        ok(join_with(parts, "\n\n"))
      }
    }
    "from-csv" => with_table(try_parse_csv(opts.input), fn(t) { t.render() })
    "from-tsv" => with_table(try_parse_tsv(opts.input), fn(t) { t.render() })
    "format"
    | "compact"
    | "ascii"
    | "html"
    | "json"
    | "csv"
    | "tsv"
    | "sort"
    | "stats" =>
      with_table(try_parse(opts.input), fn(t) {
        // The total row is appended after sorting so it stays
        // at the bottom instead of being sorted into the body.
        let table = t
        match opts.command {
          "compact" => table.render_as(Compact)
          "ascii" => table.render_as(Ascii)
          "html" => table.render_as(Html)
          "json" => table.render_as(Json)
          "csv" => table.render_csv()
          "tsv" => table.render_tsv()
          "sort" => {
            let sorted = table.sort_by(
              opts.col,
              numeric=opts.numeric,
              descending=opts.descending,
            )
            if opts.total {
              sorted.with_total_row().render()
            } else {
              sorted.render()
            }
          }
          "stats" => join_lines(table.summarize())
          _ =>
            if opts.total {
              table.with_total_row().render()
            } else {
              table.render()
            }
        }
      })
    _ => fail("error: unknown command \"\{opts.command}\"\n\n\{cli_help()}", 2)
  }
}

///|
fn try_parse_csv(input : String) -> Table? {
  try parse_csv(input) catch {
    _ => None
  } noraise {
    t => Some(t)
  }
}

///|
fn try_parse_tsv(input : String) -> Table? {
  try parse_tsv(input) catch {
    _ => None
  } noraise {
    t => Some(t)
  }
}

///|
fn with_table(table : Table?, f : (Table) -> String) -> CliResult {
  match table {
    Some(t) => ok(f(t))
    None => fail("error: could not parse input table", 1)
  }
}
