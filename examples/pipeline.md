# 示例：实验结果表流水线

输入（手写、未对齐）：

| 模型 | EM | 备注 |
|---|---:|---|
|Qwen3-4B|44.92|基线|
|递归 OV|46.33|多跳检索|

用 CLI 排序并加合计行：

```bash
moon run src/cmd/main -- sort --col 1 --numeric --desc --total \
  --input '| 模型 | EM | 备注 |\n|---|---:|---|\n|Qwen3-4B|44.92|基线|\n|递归 OV|46.33|多跳检索|'
```

输出：

| 模型     |    EM | 备注     |
| -------- | ----: | -------- |
| 递归 OV  | 46.33 | 多跳检索 |
| Qwen3-4B | 44.92 | 基线     |
| 合计     | 91.25 |          |

转 CSV、查结构问题、看统计：

```bash
moon run src/cmd/main -- csv --input '...'     # Markdown -> CSV
moon run src/cmd/main -- from-csv --input '模型,EM\n递归 OV,46.33'
moon run src/cmd/main -- check --input '...'   # 诊断，exit 1 表示有 error
moon run src/cmd/main -- stats --input '...'   # 每数值列 n/sum/mean/min/max
moon run src/cmd/main -- extract --input '...' # 从整篇文档抽全部表格
```

库内组合（MoonBit）：

```moonbit
let doc = "...整篇实验记录..."
let tables = @mdtable.extract_tables(doc)
let best = tables[0].table
  .where_at_least(1, 45.0)
  .sort_by(1, numeric=true, descending=true)
let updated = @mdtable.replace_table(doc, 0, best)
```
