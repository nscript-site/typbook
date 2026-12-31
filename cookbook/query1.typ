// Typst label / metadata / query 示例合集（对应 learning/query.typ）
//
// 预览：typst compile cookbook/query1.typ query1.pdf
//       typst compile cookbook/query1.typ "preview-{p}.png" --format png
//
// 本文件可直接运行，示例都是真实会渲染的代码，覆盖：
//   1. label：给元素贴标签，@ / ref 引用，标签作为定向 show 规则的选择器
//   2. metadata：把任意数据藏进文档，用 query 读取或用 show 渲染
//   3. query：按类型、.where、标签、selector().or() 检索全文元素
//   4. 常见误区与命令行读取方式

// ── 页面与基础排版 ───────────────────────────────────────────
#set page(width: 15cm, height: auto, margin: 1.5cm, numbering: "1", number-align: center)
#set text(font: "Noto Serif SC", size: 10pt, lang: "zh", cjk-latin-spacing: auto)
#set par(justify: true, leading: 0.85em, spacing: 1em)
#set heading(numbering: "1.")
#show raw: set text(font: "DejaVu Sans Mono", size: 8.5pt)
#set table(stroke: 0.5pt + rgb("#c9ced6"), inset: (x: 6pt, y: 4pt))

#let accent = rgb("#1b6ac9")

#show heading: set text(font: "Noto Sans SC")
#show heading.where(level: 1): set text(size: 14pt, fill: accent)
#show heading.where(level: 2): set text(size: 11.5pt, fill: rgb("#333333"))

// ── 1. label：给元素贴标签 ──────────────────────────────────
= label：给元素贴标签

在标记模式里把 `<name>` 紧跟在元素后面即可给它贴标签；标签本身不产生可见内容。
在代码模式里等价写法是 `#label("name")`。

== 引言 <sec-intro>

如 @sec-intro 所示：`@sec-intro` 是 `#ref(<sec-intro>)` 的语法糖，
会自动补上补充文字和编号。也可以自定义补充文字：

#ref(<sec-intro>, supplement: [节])（用 `supplement:` 把默认的补充文字换掉）。

`@` 引用只适用于#strong[可编号]的元素（带 `numbering` 的标题、`figure` 等）。
给普通 `block` 或 `metadata` 打标签后用 `@` 引用会报错；
这类元素用 `query` 或 `show` 来处理。

图同样可以打标签并引用：

#figure(
  rect(width: 4cm, height: 2cm, fill: rgb("#e3f2fd"), stroke: 0.8pt + accent, radius: 3pt),
  caption: [带标签的示例图],
) <fig-demo>

如 @fig-demo 所示，`figure` 自动编号，引用时显示“图 1”。

== 用标签做定向 show 规则

标签还能作为 `show` 规则的选择器，只改造带该标签的元素：

#show <warn>: it => block(
  fill: rgb("#fff8e1"),
  stroke: (left: 3pt + rgb("#f0a020")),
  inset: 8pt,
  radius: 3pt,
  it,
)

#block[这个块打了 `<warn>` 标签，所以被套上了高亮样式。] <warn>

普通的 #box[没有标签的块] 不受影响。

// ── 2. metadata：把数据藏进文档 ─────────────────────────────
= metadata：把数据藏进文档

`#metadata(value)` 生成一个#strong[不可见]元素，可携带任意 Typst 值
（字符串、数组、字典、内容等），也可打标签方便查询。

#metadata((title: "季度报告", author: "张三", version: 2)) <meta-demo>

上面这行在页面上看不到，但可以用 `query` 把值取出来：

#context {
  let m = query(<meta-demo>).first().value
  [
    标题：#m.title \
    作者：#m.author \
    版本：#m.version \
    文档中 metadata 数量：#query(metadata).len() \
    所在页：#query(<meta-demo>).first().location().page()
  ]
}

== 用 show 规则把 metadata 渲染成可见内容

`show` 规则只影响写在它#strong[后面]的内容，所以要先把规则写好，再放 metadata：

#show <meta-card>: it => block(
  fill: rgb("#eef4ff"),
  stroke: 0.5pt + rgb("#9ab7e8"),
  inset: 8pt,
  radius: 3pt,
  [#strong[#it.value.title] · v#it.value.version #h(1fr) 作者：#it.value.author],
)

#metadata((title: "季度报告", author: "张三", version: 2)) <meta-card>

打开后就是一张简单的文档信息卡；同时它的数据依然可以被 `query(<meta-card>)` 读取。

// ── 3. query：按选择器检索文档 ──────────────────────────────
= query：按选择器检索文档

`query(selector)` 返回匹配元素的数组（按文档顺序），每个元素可读取字段并用
`.location()` 取位置。它依赖排版内省，必须放在 `context` 中使用。

`query` 看到的是整篇文档，所以放在这里也能列出后面所有二级标题：

#context [
  本文二级标题：#query(heading.where(level: 2)).map(h => h.body).join("、")
]

常用选择器与实测结果：

#context [
  - 所有一级标题：`query(heading.where(level: 1)).len()` → #query(heading.where(level: 1)).len()
  - 带 `<meta-card>` 标签的元素：`query(<meta-card>).len()` → #query(<meta-card>).len()
  - 标签元素里的字段：`query(<meta-card>).first().value.title` → #query(<meta-card>).first().value.title
  - 图注：`query(<fig-demo>).first().caption` → #query(<fig-demo>).first().caption
  - 并集：`query(selector(heading).or(metadata)).len()` → #query(selector(heading).or(metadata)).len()
]

元素常用字段：`heading` 有 `.level`、`.body`、`.location()`；`figure` 有
`.kind`、`.caption`、`.body`；`metadata` 有 `.value`、`.location()`。

// ── 4. 常见误区与外部读取 ───────────────────────────────────
= 常见误区与外部读取

- `@` 引用目标必须是可编号元素：给 `block` / `metadata` 打标签后用 `@` 引用会报错，改用 `query` 或 `show`。
- `show <label>` 规则要写在目标元素之前才生效；写在后面不会作用于它。
- `query` 必须在 `#context` 里调用；在 `context` 外直接写 `#query(heading)` 会报 `can only be used when context is known`。
- `metadata` 默认不可见：要么用 `show` 渲染出来，要么用 `query` 读取。

外部工具也可以用命令行读取文档里的 metadata（`typst query` 旧写法已弃用，推荐 `typst eval`）：

```bash
typst eval 'query(<meta-card>).first().value' \
  --in cookbook/query1.typ
# 输出：{"title":"季度报告","author":"张三","version":2}
```
