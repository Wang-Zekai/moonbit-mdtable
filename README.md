# moonbit-mdtable

用 MoonBit 实现的 Markdown（GFM）表格工具库：解析、规范化渲染与列排序，
特别处理中文等 CJK 宽字符的显示宽度对齐。

> 2026 MoonBit 国产基础软件开源大赛 12 月黑客松参赛项目。
> `parse` / `render` / `sort_by` 已实现并有测试覆盖（`moon test` 8 项通过）。

## 为什么做这个

Markdown 表格在 README、实验记录、数据汇报里无处不在，但手写对齐很痛苦，
尤其是中英文混排时按字符数补空格必然错位。本库提供：

- **解析**：GFM 表格文本 → 结构化 `Table`（表头、对齐方式、行数据），
  支持转义竖线 `\|`、行内代码中的竖线、缺省首尾竖线；短行自动补空，
  长行与非法分隔行报错并带行号。
- **渲染**：`Table` → 对齐规范的 Markdown，按显示宽度（CJK 宽字符计 2）
  补齐空格，渲染幂等，输出可直接贴回文档且 diff 友好。
- **排序**：按列排序，支持文本/数值比较与降序；数值模式下非数值单元格排最后。

## API

```moonbit
/// 解析 GFM 表格文本
pub fn parse(input : String) -> Table raise ParseError

/// 渲染为对齐的 Markdown 表格（CJK 显示宽度感知）
pub fn Table::render(self : Table) -> String

/// 按第 col 列排序（0 起），numeric 按数值比较，descending 降序
pub fn Table::sort_by(
  self : Table,
  col : Int,
  numeric~ : Bool = false,
  descending~ : Bool = false,
) -> Table

/// 显示宽度（CJK 宽字符计 2）
pub fn display_width(s : String) -> Int
```

## 示例

输入（对齐凌乱、中英文混排）：

```markdown
| 模型 | EM | 备注 |
|---|---:|---|
|Qwen3-4B|44.92|基线|
|递归 OV|46.33|多跳检索|
```

`parse(input).sort_by(1, numeric=true, descending=true).render()` 输出：

```markdown
| 模型     |    EM | 备注     |
| -------- | ----: | -------- |
| 递归 OV  | 46.33 | 多跳检索 |
| Qwen3-4B | 44.92 | 基线     |
```

可运行示例在 `src/cmd/main/`：

```bash
moon run src/cmd/main
```

## 开发

```bash
moon check   # 类型检查
moon test    # 运行测试
moon fmt     # 格式化
```

## 路线图

- [x] 骨架：模块/包结构、类型定义
- [x] 解析器：分隔行、对齐标记、转义与行内代码竖线、行号诊断
- [x] 渲染器：显示宽度计算（CJK/全角）、对齐补空格、幂等
- [x] 列排序：文本/数值、升序/降序
- [ ] 筛选行、增删列、TSV 互转
- [ ] 更多边界测试（空表、单列、超长单元格）

## License

MIT
