// 由 learning/process.md 转换生成（Pandoc 转 Typst 后套用 template/template.typ 的样式）
#import "template/template.typ": *
#show: template

= Typst 处理 `.typ` 文件的流程
#blockquote[
一句话印象：Typst 的编译器把"写文档"拆成了#strong[解析 → 求值 →
排版（多轮迭代收敛）→ 导出]四段；
每一步都可以单独缓存，所以毫秒级增量编译才成立。
]

== 1. 全景管道
```
.typ 源文件（及 import/include 的文件、图片、字体、@preview 包）
   │
   │  ① 解析        typst-syntax   → 容错的语法树（CST）+ 源码位置 span
   ▼
语法树（标记 / 代码 / 数学三种节点混排）
   │
   │  ② 求值        typst-eval     → 执行代码、展开函数、收集 set/show 规则
   ▼
内容树 content + 样式链 styles（逻辑结构，还不知道页码、行号）
   │
   │  ③ 实现 + 排版  typst-realize + typst-layout
   │                 → 应用 show 规则、文本整形、断行断页、构建页面
   │                 → 同时收集内省信息（标签、标题、计数器、query）
   │                 → 多轮迭代，直到内省结果稳定
   ▼
Document（分页文档：每页一棵 Frame 树 = 字形 + 图形 + 图片 + 链接）
   │
   │  ④ 导出        typst-pdf / typst-render / typst-svg / typst-html
   ▼
PDF / PNG / SVG / HTML
```

#strong[核心思想：编译和渲染是分开的。] `typst::compile`
只负责产出与输出格式无关的 `Document`；PDF、PNG、SVG、HTML
只是同一份布局结果的不同"渲染后端"。

== 2. 输入：World 提供一切外部依赖
Typst 编译器本体不直接碰磁盘，而是通过一个 `World` 接口向外部要东西：

#align(center)[#table(
  columns: 2,
  align: (col, row) => (auto,auto,).at(col),
  inset: 6pt,
  [需要的东西], [说明],
  [源文件 `source(id)`],
  [主文件以及 `#import` / `#include` 引入的 `.typ`],
  [资源文件 `file(id)`],
  [图片、CSV、字体文件等],
  [字体],
  [系统字体 + 内嵌字体 + `--font-path` 额外目录],
  [包],
  [`@preview/xxx` 从 Typst Universe 下载并缓存到本地；也可用本地包目录],
  [时钟 `today()`],
  [`datetime.today()` 的来源（会参与缓存键）],
  [输入参数 `sys.inputs`],
  [命令行 `--input key=value` 传入],
)
]

- `--root` 决定项目根，绝对路径 `/...` 只能在根内解析，防止越权读文件。
- 命令行工具、IDE（如 tinymist）、网页版各自实现一个 World（如
  `SystemWorld`），#strong[编译器核心完全相同]。

== 3. ① 解析（typst-syntax）
- 把字节流解析成#strong[无损语法树（CST）]：保留所有空白、注释，便于格式化、高亮和
  IDE 定位。
- 节点分为 #strong[标记 / 代码 / 数学]
  三套语法，但共用同一棵树，`#`、`[...]`、`$...$` 只是切换节点的语法糖。
- 解析器#strong[容错]：遇到错误不会中断，而是生成错误节点并继续，从而一次性报出多个语法错误。
- 每个节点记录源码区间 `span`，后续所有报错、警告都用它指回源码位置。

== 4. ② 求值（typst-eval）
把语法树"执行"成#strong[内容树（content）]，这一阶段#strong[不关心页面尺寸、位置]：

+ 标记模式 → 生成内容元素：文字、标题（`heading`）、列表、表格等；
+ 代码模式 → 真正的程序执行：`let`
  绑定、函数/闭包调用、`if`/`for`/`while`、数组/字典运算、模块导入；
+ 数学模式 → 生成公式内容元素；
+ #strong[`set` 规则]被收集进#strong[样式链（styles）]，`show`
  规则也被注册为样式——此时只是"登记"，真正应用留到下一阶段；
+ `context`、`state`、计数器等依赖排版环境的东西#strong[不在此时定值]，而是留在内容树里等排版时解析。

求值的输出是一棵扁平的逻辑内容树，后面排版引擎可以按 HTML
式的盒子模型逐层处理它。

== 5. ③ 实现与排版（typst-realize + typst-layout）
这是最重的一步，把逻辑结构变成#strong[精确到坐标的页面帧]：

- #strong[应用样式与 show
  规则]：按顺序匹配选择器（字符串、正则、标签、元素函数、`.where(...)`），把命中的元素替换成规则返回的内容；`context`
  在这里求值，读取当前位置/样式/计数器。
- #strong[状态与计数器]：`state` 的更新按文档流顺序执行；计数器递增；带
  `<label>` 的元素获得唯一位置（locator），供 `@引用` 使用。
- #strong[文本排版]：字体选择与回退 → 字形整形（shaping）→ 计算宽度 →
  断行（连字符）→ 生成段落。
- #strong[块级布局]：盒子、列、分页、分栏、浮动体、脚注、表格与网格，把内容拆进一页页的
  `Frame`。
- #strong[内省收集（introspector）]：记录每个标签、标题、查询匹配元素的位置与元数据，供
  `query`、`ref`、目录（outline）、页眉页脚使用。

#strong[为什么要多轮迭代？] 因为有些内容"排版后才知道"：

- 页眉要显示"第 3 页 / 共 10 页" → 总页数\_layout 完才知道；
- 目录、交叉引用、`query()` 的结果取决于目标元素最终落在哪一页；
- `state` 驱动的"续表"需要知道前面内容已经排到哪。

所以 Typst
会#strong[用上一轮的内省结果再来一轮排版]，循环到结果不再变化（通常 2
轮；上限约 5 轮，超过就给出 "layout did not converge" 警告）。

== 6. 产物：Document 与导出
排版结果是 `Document`：一组页面，每页是一棵 `Frame`
树，里面只有几何信息——字形及位置、颜色、路径、图片引用、链接/元数据。

导出完全是"只读"的，不改变排版：

#align(center)[#table(
  columns: 3,
  align: (col, row) => (auto,auto,auto,).at(col),
  inset: 6pt,
  [导出器], [产物], [做什么],
  [`typst-pdf`],
  [PDF],
  [字体子集嵌入、大纲书签、超链接、元数据、压缩],
  [`typst-render`],
  [PNG],
  [逐页光栅化（`typst compile x.typ x-{p}.png --format png`）],
  [`typst-svg`],
  [SVG],
  [逐页转矢量图],
  [`typst-html`],
  [HTML],
  [较新版本的实验性 HTML 后端（`--format html`）],
)
]

同一个 `Document` 可零成本导出成多种格式；PDF
与预览（PNG）看到的是同一份排版。

== 7. 增量编译：为什么 `typst watch` 几乎瞬间刷新
- 编译器函数普遍用 #strong[comemo]
  做记忆化（memoization）：以"参数内容的哈希值"为键缓存结果。
- 源文件是带版本的跟踪对象（tracked）；`query`、字体等也被组织成可追踪依赖。
- 修改一行文本 →
  只有依赖它的求值/排版节点缓存失效，其余复用上一次的结果；改文件 A
  不影响未依赖 A 的内容。
- 多轮排版迭代之间本身也靠缓存复用，代价很低。
- 因此：#strong[watch 模式快]（热缓存）；冷启动 CLI 也快（一轮纯 Rust
  编译）。

== 8. 诊断与错误
- 解析、求值、排版任一阶段发现的问题都包装成 `SourceDiagnostic`：带源码
  `span`、级别（error / warning）、可选 `hint`。
- 错误尽量不中断后续阶段：语法错后继续解析、排版警告后继续生成页面。
- `typst compile`
  命中错误时返回非零退出码，并在终端用彩色片段指出具体位置；watch
  模式保留上一次成功产物或显示错误。

== 9. 从命令行走一遍完整流程
```bash
# 一次编译：World 读文件/字体/包 → 解析 → 求值 → 多轮排版 → 导出 PDF
typst compile main.typ main.pdf

# 监听改动：文件变更触发增量重编译，只重算受影响部分
typst watch main.typ main.pdf

# 只求值一段代码（在文档上下文中），查看值或内容
typst eval '1 + 2'

# 查询文档中匹配的元素（依赖内省结果）
typst query main.typ '<my-label>'

# 列出可用字体（World 的字体部分）
typst fonts
```

在代码里嵌入时，只需实现 `World`，然后：

```rust
let doc = typst::compile(&world).output?;   // 解析 + 求值 + 排版（含迭代）
// 之后按需导出：typst_pdf::pdf(&doc, ...) / typst_render::render(...)
```

== 10. 这些流程解释了哪些语言现象
#align(center)[#table(
  columns: 2,
  align: (col, row) => (auto,auto,).at(col),
  inset: 6pt,
  [现象], [根源],
  [`show` / `set` 规则只影响它#strong[后面]的片段],
  [规则在求值阶段按文档顺序登记，作用于其后的内容],
  [`show` 能做任意重写，而 `set` 只是改默认值],
  [`show` 在实现阶段匹配并替换元素；`set` 只是写入样式链],
  [读页码/计数/样式必须包 `#context`],
  [这些值排版时才存在，求值阶段拿不到],
  [`state` 能实现跨页续表],
  [状态在排版流中按顺序更新，并跨页保持],
  [交叉引用、目录自动正确],
  [排版后内省收集位置，必要时多跑一轮收敛],
  [改文件名/字体后整体重排],
  [字体和源文件都是 World 输入，变化会使相关缓存失效],
  [预览 PNG 和最终 PDF 完全一致],
  [两者共享同一份 `Document`，只是导出后端不同],
)
]
