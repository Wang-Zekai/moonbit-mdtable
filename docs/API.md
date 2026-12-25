# moonbit-mdtable API 参考

所有函数位于包 `Wang-Zekai/moonbit-mdtable`（`src/`），核心类型
`Table { header, aligns, rows }` 与 `Align { Default, Left, Center, Right }`。
除标注外，变换函数都返回新表、不修改原表；越界索引一般为 no-op 或返回空。

## 解析与抽取（mdtable.mbt / extract.mbt）

| API | 说明 |
|---|---|
| `parse(input) -> Table raise ParseError` | 解析 GFM 表格；转义 `\|`、多反引号代码段内竖线、缺省首尾竖线；短行补空、长行报错带行号 |
| `try_parse(input) -> Table?` | 不抛错版 |
| `extract_tables(doc) -> Array[LocatedTable]` | 从 Markdown 文档抽取全部表格（跳过围栏代码块），带 1 起行号范围 |
| `replace_table(doc, index, table) -> String` | 把第 index 张表渲染后写回文档，其余文本不动 |
| `count_tables(doc)`, `is_delimiter_row(line)`, `has_table_pipe(line)`, `split_lines(doc)` | 辅助判断 |

## 渲染（render.mbt / delimited.mbt）

| API | 说明 |
|---|---|
| `Table::render()` | 对齐 Markdown，CJK 显示宽度感知，幂等 |
| `Table::render_as(style)` | `Pretty / Compact / NoOuterPipes / Ascii / Html / Json` |
| `Table::render_csv() / render_tsv() / render_delimited(sep)` | 分隔文本，RFC 4180 引号 |
| `parse_csv / parse_tsv / parse_delimited / parse_delimited_auto` | 分隔文本 → 表（首行为表头），`sniff_separator` 自动嗅探 |
| `escape_cell / escape_html / escape_json` | 各格式转义 |

## 列与行操作（columns.mbt / rows.mbt）

列：`column_index / has_column / column / column_named / select_columns /
select_named / drop_column / drop_named / insert_column / append_column /
rename_column / rename_named / move_column / map_column / set_cell / cell /
set_align / transpose / column_widths`

行：`filter_rows / where_eq / where_contains / where_at_least / head / tail /
append_row / insert_row / delete_row / dedupe / drop_empty_rows / fill_down /
fill_empty / trim_cells / reverse_rows / sort_by / sort_by_keys / concat /
make_table / map_all_cells`

## 聚合与连接（aggregate.mbt / join.mbt）

`numeric_column / sum / mean / min_value / max_value / median / count_filled /
distinct / group_by(op=sum|mean|count|min|max) / value_counts / with_total_row /
summarize / format_number`

`join(other, key, kind=Inner|LeftJoin)` 按共享键列连接（重名列加 `_r`）；
`infer_type(col) -> Integer|Float|Boolean|Date|Text|Empty`、`schema()`、
`auto_align()` 按推断类型设对齐。

## 诊断（diagnose.mbt）

`diagnose(text) -> Array[Diagnostic]` 一次报全部结构问题（分隔行非法、
行列数不齐、空/重复表头、未闭合代码段），带行列定位；
`Table::validate()` 检查已解析表（空单元格、数值/非数值混排）；
`has_errors` / `format_diagnostics` / `Diagnostic::to_string`。

## 文本宽度（text.mbt）

`char_width / display_width`（CJK 计 2）；`char_display_width / text_width`
（零宽组合字符计 0、emoji 计 2）；`truncate_width` 按显示宽度截断不劈宽字符；
`wrap_width` 按显示宽度换行（CJK 硬折）；`strip_inline` 去行内 Markdown；
`Table::plain_text()` 全表去标记。

## CLI（cli.mbt / src/cmd/main）

`run_cli(args) -> CliResult { output, exit_code }` 为纯函数，命令：
`format / compact / ascii / html / json / csv / tsv / from-csv / from-tsv /
sort / check / stats / extract / help / version`，选项
`--input <text>`（`\n` `\t` 解码）、`--col n`、`--numeric`、`--desc`、`--total`。

```bash
moon run src/cmd/main -- sort --col 1 --numeric --desc
moon run src/cmd/main -- check --input '| a |\n|---|\n| 1 |'
```

> 注：本文件为 GitHub Actions 配置，启用时移到 `.github/workflows/ci.yml`（当前推送 token 无 workflow 权限，故暂存 docs/）。
