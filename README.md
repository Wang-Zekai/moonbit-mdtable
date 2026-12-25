# moonbit-mdtable

用 MoonBit 实现的 Markdown（GFM）表格工具库：解析、文档抽取、多风格渲染、
列/行操作、CSV/TSV 互转、诊断、聚合、表连接与 CLI，
特别处理中文等 CJK 宽字符的显示宽度对齐。

> 2026 MoonBit 国产基础软件开源大赛 12 月黑客松参赛项目。
> 完整 API 见 [docs/API.md](docs/API.md)，示例见
> [examples/pipeline.md](examples/pipeline.md)，变更见 [CHANGELOG.md](CHANGELOG.md)。

## 为什么做这个

Markdown 表格在 README、实验记录、数据汇报里无处不在，但手写对齐很痛苦，
尤其是中英文混排时按字符数补空格必然错位；把表格从文档里抠出来处理、
再写回去更麻烦。本库提供一整条流水线：

- **解析**：GFM 表格 → 结构化 `Table`，支持转义 `\|`、多反引号代码段内竖线、
  缺省首尾竖线；短行补空，长行报错带行号。
- **文档抽取**：`extract_tables` 从整篇 Markdown 抽全部表格（跳过围栏代码块、
  带行号），`replace_table` 处理完写回原文档。
- **渲染**：对齐 Markdown（CJK 计宽 2、幂等）/ Compact / 无外框 /
  ASCII 网格 / HTML / JSON / CSV / TSV。
- **操作**：选列、删列、插列、改名、移动、映射、转置；筛选、去重、
  前向填充、多键排序、拼接；按共享键 join；类型推断与 auto_align。
- **聚合**：sum/mean/median/min/max、group_by、value_counts、合计行、summarize。
- **诊断**：`diagnose` 一次报全部结构问题并定位行列，`validate` 查空单元格与混排。
- **文本**：零宽/emoji 感知宽度、按宽度截断与换行、去行内 Markdown。

## 快速开始

```moonbit
let table = @mdtable.parse(
  "| 模型 | EM | 备注 |\n|---|---:|---|\n|Qwen3-4B|44.92|基线|\n|递归 OV|46.33|多跳检索|",
)
println(table.sort_by(1, numeric=true, descending=true).render())
```

输出（中英文混排按显示宽度对齐）：

```markdown
| 模型     |    EM | 备注     |
| -------- | ----: | -------- |
| 递归 OV  | 46.33 | 多跳检索 |
| Qwen3-4B | 44.92 | 基线     |
```

文档级流水线：

```moonbit
let tables = @mdtable.extract_tables(doc)          // 抽全部表格
let best = tables[0].table.where_at_least(1, 45.0) // 筛选
let updated = @mdtable.replace_table(doc, 0, best) // 写回
```

## CLI

```bash
moon run src/cmd/main -- sort --col 1 --numeric --desc   # 内置示例表排序
moon run src/cmd/main -- format --input '| a |\n|---|\n| 1 |'
moon run src/cmd/main -- csv --input '...'               # Markdown -> CSV
moon run src/cmd/main -- from-csv --input 'x,y\n1,2'     # CSV -> Markdown
moon run src/cmd/main -- check --input '...'             # 诊断（error 时 exit 1）
moon run src/cmd/main -- stats --input '...'             # 数值列统计
moon run src/cmd/main -- extract --input '...'           # 抽文档中全部表格
moon run src/cmd/main -- help
```

## 开发

```bash
moon check   # 类型检查
moon test    # 运行测试（38 项）
moon fmt     # 格式化
```

CI 配置见 `docs/ci-workflow.yml`（启用时移到 `.github/workflows/ci.yml`）：
fmt / check / test / CLI smoke。

## 路线图

- [x] 骨架：模块/包结构、类型定义
- [x] 解析器：分隔行、对齐标记、转义与代码段竖线、行号诊断
- [x] 渲染器：显示宽度（CJK/全角/零宽/emoji）、多风格、幂等
- [x] 文档抽取与写回、列/行操作、筛选、增删列、转置
- [x] CSV/TSV 互转（RFC 4180）、诊断、聚合、join、类型推断
- [x] CLI、CI 配置、API 文档、边界测试
- [ ] 流式大表处理、更多分隔符方言、mooncakes 发布

## License

MIT
