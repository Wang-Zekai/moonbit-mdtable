///|
fn main {
  let input =
    #| | 模型 | EM | 备注 |
    #| |---|---:|---|
    #| |Qwen3-4B|44.92|基线|
    #| |递归 OV|46.33|多跳检索|
  let table = @mdtable.parse(input)
  println(table.sort_by(1, numeric=true, descending=true).render())
}
