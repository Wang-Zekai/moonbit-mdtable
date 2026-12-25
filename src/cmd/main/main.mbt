///|
fn main {
  let args = @env.args()
  // Drop the program name; keep everything after it.
  let rest : Array[String] = []
  for i, arg in args {
    if i > 0 {
      rest.push(arg)
    }
  }
  let result = @mdtable.run_cli(rest)
  println(result.output)
  if result.exit_code != 0 {
    @env.exit(result.exit_code)
  }
}
