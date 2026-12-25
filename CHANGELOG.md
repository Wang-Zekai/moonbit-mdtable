# Changelog

## 0.2.0 (2026-12-25)

- 文档抽取：`extract_tables` / `replace_table`（跳过围栏代码块、带行号）
- 多风格渲染：Compact / NoOuterPipes / ASCII / HTML / JSON
- 列操作：select/drop/insert/append/rename/move/map/transpose
- 行操作：filter/where_*/dedupe/fill_down/多键排序/concat
- CSV/TSV 互转（RFC 4180 引号、分隔符嗅探）
- 诊断：`diagnose` / `validate`，行列定位
- 聚合：sum/mean/median/group_by/value_counts/summarize/合计行
- 表连接 join（inner/left）与列类型推断、auto_align
- 文本宽度：零宽/emoji、截断、换行、去行内 Markdown
- CLI：format/sort/convert/check/stats/extract 等命令
- CI（GitHub Actions：fmt/check/test/CLI smoke）与 API 文档

## 0.1.0 (2026-12-25)

- GFM 表格解析（转义/代码段竖线）、CJK 显示宽度对齐渲染、按列排序
