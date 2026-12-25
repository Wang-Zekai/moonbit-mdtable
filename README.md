# moonbit-mdtable

用 MoonBit 实现的 Markdown（GFM）表格工具库：解析、规范化渲染与列操作，
特别处理中文等 CJK 宽字符的显示宽度对齐。

> 状态：初始骨架（2026 MoonBit 国产基础软件开源大赛 12 月黑客松参赛项目）。
> API 为规划稿，实现与测试在持续提交中；下文标注「规划」的功能尚未完成。

## 为什么做这个

Markdown 表格在 README、实验记录、数据汇报里无处不在，但手写对齐很痛苦，
尤其是中英文混排时按字符数补空格必然错位。本库提供：

- **解析**（规划）：GFM 表格文本 → 结构化 `Table`（表头、对齐方式、行数据），
  支持转义竖线 `\|`、行内代码中的竖线、缺省首尾竖线。
- **渲染**（规划）：`Table` → 对齐规范的 Markdown，按显示宽度（CJK 宽字符计 2）
  补齐空格，输出可直接贴回文档且 diff 友好。
- **列操作**（规划）：按列排序（文本/数值）、筛选行、增删列、转 TSV。
- **校验**（规划）：列数不一致、分隔行非法等错误给出带行号的诊断。

## 规划 API（草案）

```moonbit
/// 解析 GFM 表格文本
pub fn parse(input : String) -> Table raise ParseError

/// 渲染为对齐的 Markdown 表格
pub fn Table::render(self : Table) -> String

/// 按第 col 列排序，numeric=true 时按数值比较
pub fn Table::sort_by(self : Table, col : Int, numeric : Bool) -> Table
```

## 示例（预期行为）

输入（对齐凌乱、中英文混排）：

```markdown
| 模型 | EM | 备注 |
|---|---:|---|
|Qwen3-4B|44.92|基线|
|递归 OV|46.33|多跳检索|
```

规范化输出：

```markdown
| 模型     |    EM | 备注     |
| -------- | ----: | -------- |
| Qwen3-4B | 44.92 | 基线     |
| 递归 OV  | 46.33 | 多跳检索 |
```

可运行示例见 `examples/`（骨架占位，随实现补齐）。

## 开发

```bash
moon check   # 类型检查
moon test    # 运行测试
moon fmt     # 格式化
```

## 路线图

- [ ] 骨架：模块/包结构、类型定义、占位测试
- [ ] 解析器：分隔行、对齐标记、转义与行内代码竖线
- [ ] 渲染器：显示宽度计算（CJK/全角）、对齐补空格
- [ ] 列操作：排序、筛选、增删列、TSV 互转
- [ ] 错误诊断与边界测试（空表、单列、超长单元格）

## License

MIT
