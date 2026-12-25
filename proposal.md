# moonbit-mdtable 项目申报书

- 赛事：2026 MoonBit 国产基础软件开源大赛 12月黑客松
- 项目：moonbit-mdtable：MoonBit Markdown 表格解析与对齐渲染工具库
- 方向：新项目申报-不参与季度评选
- 申报人：王泽恺（北京大学），GitHub Wang-Zekai
- 仓库：https://github.com/Wang-Zekai/moonbit-mdtable ，MIT

## 背景
Markdown 表格在中英文混排时按字符数对齐会错位，MoonBit 生态缺少处理 CJK 显示宽度的表格工具库。

## 目标
用 MoonBit 实现 GFM 表格解析、规范化渲染（CJK 宽字符计宽2、渲染幂等）、列操作（排序/增删列）与格式诊断，配套示例与测试。

## 功能设计
Table 数据模型；parse 处理转义竖线与行内代码内竖线；render 按显示宽度对齐；sort_by 等列操作；TSV 互转。

## 实施计划
骨架已推送；随后实现解析器、渲染器、列操作，补测试与示例，持续提交。

## 验收标准
公开仓库持续提交、清晰 README、可运行示例、必要测试通过、开源合规。
